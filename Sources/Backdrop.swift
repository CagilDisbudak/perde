import AppKit

struct DesktopImage: Codable, Equatable {
    var url: URL
    var scaling: Int?
    var clip: Bool?
    var rgb: [CGFloat]?

    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.url.standardizedFileURL == rhs.url.standardizedFileURL && lhs.scaling == rhs.scaling
            && lhs.clip == rhs.clip && lhs.rgb == rhs.rgb
    }

    @MainActor static func read(_ screen: NSScreen) -> Self? {
        let workspace = NSWorkspace.shared
        guard let url = workspace.desktopImageURL(for: screen), url.isFileURL else { return nil }
        let options = workspace.desktopImageOptions(for: screen)
        let fill = (options?[.fillColor] as? NSColor)?.usingColorSpace(.sRGB)
        return DesktopImage(
            url: url, scaling: (options?[.imageScaling] as? NSNumber)?.intValue,
            clip: (options?[.allowClipping] as? NSNumber)?.boolValue,
            rgb: fill.map { [$0.redComponent, $0.greenComponent, $0.blueComponent] })
    }

    @MainActor func install(_ screen: NSScreen) throws {
        var options: [NSWorkspace.DesktopImageOptionKey: Any] = [:]
        if let scaling { options[.imageScaling] = NSNumber(value: scaling) }
        if let clip { options[.allowClipping] = NSNumber(value: clip) }
        if let rgb, rgb.count == 3 {
            options[.fillColor] = NSColor(srgbRed: rgb[0], green: rgb[1], blue: rgb[2], alpha: 1)
        }
        try NSWorkspace.shared.setDesktopImageURL(url, for: screen, options: options)
    }
}

/// macOS can momentarily composite the system wallpaper instead of app windows
/// during a Space transition. Keep a recoverable still behind the live layer.
@MainActor final class Backdrop {
    private struct Backup: Codable {
        let original: DesktopImage
        var frame: URL
        var previous: URL?
    }
    private let folder: URL
    private let journal: URL
    private var backups: [String: Backup] = [:]
    private var applied: [String: DesktopImage] = [:]
    private var loadFailed = false
    private var syncing = false

    init(root: URL) {
        folder = root.appendingPathComponent("Gecis", isDirectory: true)
        journal = folder.appendingPathComponent("ekranlar.json")
        if FileManager.default.fileExists(atPath: journal.path) {
            do { backups = try JSONDecoder().decode([String: Backup].self, from: Data(contentsOf: journal)) }
            catch { loadFailed = true }
        }
    }

    private func record(_ value: Backup?, for id: String) throws {
        var next = backups
        next[id] = value
        try Storage.ensure(folder)
        try JSONEncoder().encode(next).write(to: journal, options: .atomic)
        let prior = backups[id]
        backups = next
        // Keep only images that are still needed by a display or a pending recovery.
        for path in [prior?.frame, prior?.previous].compactMap({ $0 }) {
            guard path.deletingLastPathComponent().standardizedFileURL == folder.standardizedFileURL,
                  path.pathExtension == "jpg",
                  !next.values.contains(where: { $0.frame == path || $0.previous == path }) else { continue }
            try? FileManager.default.removeItem(at: path)
        }
    }

    func sync(_ movie: Movie?, screens: [NSScreen], selected: String, scale: Scale) throws {
        guard !syncing else { return }
        syncing = true
        defer { syncing = false }
        var firstError: Error?
        for screen in screens {
            let id = screen.code
            let target = (selected == "all" || selected == id) ? movie : nil
            do {
                try update(id: id, movie: target, scale: scale, read: { DesktopImage.read(screen) },
                           install: { try $0.install(screen) })
            } catch { firstError = firstError ?? error }
        }
        if let firstError { throw firstError }
    }

    func update(id: String, movie: Movie?, scale: Scale, read: () -> DesktopImage?,
                install: (DesktopImage) throws -> Void) throws {
        if movie == nil && backups[id] == nil { return }
        guard !loadFailed else { throw PerdeError("Önceki duvar kâğıdının kaydı okunamadı.") }
        let destination = movie.map { folder.appendingPathComponent($0.id + ".jpg") }
        let desired = destination.map {
            DesktopImage(url: $0, scaling: Int((scale == .stretch ? NSImageScaling.scaleAxesIndependently
                : .scaleProportionallyUpOrDown).rawValue), clip: scale == .fill, rgb: [0, 0, 0])
        }
        if let desired, applied[id] == desired { return }
        guard let current = read() else { return }
        let old = backups[id]
        if let old, current.url.standardizedFileURL != old.frame.standardizedFileURL,
           current.url.standardizedFileURL != old.previous?.standardizedFileURL {
            // A different Space or an explicit user choice. Never replace an unrelated wallpaper.
            applied[id] = nil
            return
        }
        guard let movie, let desired else {
            guard let old else { return }
            try install(old.original)
            applied[id] = nil
            try record(nil, for: id)
            return
        }
        let files = FileManager.default
        guard let original = old?.original ?? (files.isReadableFile(atPath: current.url.path) ? current : nil),
              original.url.deletingLastPathComponent().standardizedFileURL != folder.standardizedFileURL
        else { return }
        try Storage.ensure(folder)
        if !files.fileExists(atPath: desired.url.path) {
            try Data(contentsOf: movie.poster).write(to: desired.url, options: .atomic)
        }
        // Commit the restore information before making any system change.
        let entry = Backup(original: original, frame: desired.url, previous: old == nil ? nil : current.url)
        try record(entry, for: id)
        do {
            try install(desired)
            applied[id] = desired
        } catch {
            try record(old, for: id)
            throw error
        }
    }
}
