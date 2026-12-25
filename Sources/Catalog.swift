import AppKit
import Foundation

struct Entry: Identifiable {
    let id: UUID
    let source: String
    let name: String
}

// The system catalog is a read-only template. The only preference we set points
// to a separate Perde catalog. Never replace another app's preference or the index.
final class Catalog {
    typealias Object = [String: Any]
    private let category = "EA8E59BB-A21F-4420-87B1-C36EE91ECB06"
    private let group = "54C8CB8C-BE57-4297-BAE9-BB38E6115CA1"
    private let key = "AerialManifestLocalPathOverride" as CFString
    private let domain = "com.apple.wallpaper.aerial" as CFString
    private let fm = FileManager.default
    private let sandbox: URL?
    private var testValue: String?
    private let base: URL
    init(testRoot: URL? = nil) {
        sandbox = testRoot
        let support =
            testRoot ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        base = support.appendingPathComponent("com.apple.wallpaper/aerials")
    }
    static var supported: Bool {
        let major = ProcessInfo.processInfo.operatingSystemVersion.majorVersion
        return major == 26 || major == 27
    }
    private var manifest: URL { base.appendingPathComponent("Perde/entries.json") }
    private var original: URL {
        let existing = base.appendingPathComponent("manifest/entries.json")
        if fm.fileExists(atPath: existing.path) { return existing }
        return URL(
            fileURLWithPath:
                "/System/Library/ExtensionKit/Extensions/WallpaperAerialsExtension.appex/Contents/Resources/entries.json"
        )
    }
    private func video(_ id: UUID) -> URL { base.appendingPathComponent("videos/\(id.uuidString).mov") }
    private func thumbnail(_ id: UUID) -> URL { base.appendingPathComponent("thumbnails/\(id.uuidString).png") }
    private var override: String? {
        if sandbox != nil { return testValue }
        guard let value = CFPreferencesCopyAppValue(key, domain) else { return nil }
        return value as? String ?? "<unknown>"
    }
    var enabled: Bool { override == manifest.path }
    private func point(to value: String?) throws {
        if sandbox != nil {
            testValue = value
            return
        }
        let old = override
        CFPreferencesSetAppValue(key, value as CFString?, domain)
        guard CFPreferencesAppSynchronize(domain), override == value else {
            CFPreferencesSetAppValue(key, old as CFString?, domain)
            CFPreferencesAppSynchronize(domain)
            throw PerdeError("macOS kişisel katalog ayarını kabul etmedi.")
        }
    }
    private func read(_ url: URL) throws -> Object {
        guard let dict = try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? Object,
            let assets = dict["assets"] as? [Object], !assets.isEmpty,
            let groups = dict["categories"] as? [Object], !groups.isEmpty
        else {
            throw PerdeError("macOS kataloğu tanınamadı. Herhangi bir değişiklik yapılmadı.")
        }
        return dict
    }
    func entries() throws -> [Entry] {
        guard fm.fileExists(atPath: manifest.path) else { return [] }
        let contents = try read(manifest)
        let items = contents["assets"] as! [Object]
        let entries = items.compactMap { item -> Entry? in
            guard (item["categories"] as? [String]) == [category],
                let key = item["shotID"] as? String, key.hasPrefix("PERDE_"),
                let id = UUID(uuidString: item["id"] as? String ?? ""),
                let name = item["accessibilityLabel"] as? String,
                item["url-4K-SDR-240FPS"] as? String == video(id).absoluteString
            else { return nil }
            return Entry(id: id, source: String(key.dropFirst(6)), name: name)
        }
        if entries.isEmpty { throw PerdeError("Bu katalog Perde’ye ait değil. Üzerine yazılmadı.") }
        return entries
    }
    private func makeData(_ list: [Entry]) throws -> Data {
        var template = try read(original)
        var assets = template["assets"] as! [Object]
        var cats = template["categories"] as! [Object]
        guard let first = list.first, !cats.contains(where: { ($0["id"] as? String) == category }) else {
            throw PerdeError("Bu kategoriyi güvenle eklemek mümkün değil.")
        }
        let pic = thumbnail(first.id).absoluteString
        var info: Object = [
            "id": group, "localizedNameKey": "Perde", "localizedDescriptionKey": "Perde",
            "preferredOrder": 0, "previewImage": pic, "representativeAssetID": first.id.uuidString,
        ]
        let sub = info
        info["id"] = category
        info["subcategories"] = [sub]
        info["preferredOrder"] = 1
        cats.append(info)
        for (n, e) in list.enumerated() {
            let element: Object = [
                "id": e.id.uuidString, "accessibilityLabel": e.name, "localizedNameKey": e.name,
                "categories": [category], "subcategories": [group], "shotID": "PERDE_" + e.source,
                "showInTopLevel": true,
                "preferredOrder": n, "includeInShuffle": false, "pointsOfInterest": [String: String](),
                "previewImage": thumbnail(e.id).absoluteString, "url-4K-SDR-240FPS": video(e.id).absoluteString,
            ]
            assets.append(element)
        }
        template["assets"] = assets
        template["categories"] = cats
        return try JSONSerialization.data(withJSONObject: template, options: [.withoutEscapingSlashes])
    }
    private func check() throws {
        guard Self.supported || sandbox != nil else { throw PerdeError("Katalog macOS 26 ve 27 içindir.") }
        if let existing = override, existing != manifest.path {
            throw PerdeError(
                "Başka bir özel katalog kullanılıyor. Perde bu ayarı değiştirmedi. Ekran koruyucu seçeneğini kullanabilirsin."
            )
        }
    }
    static let linkedSource = "FOLLOW"
    static let linkedTitle = "Perde • Seçili video"

    func install(_ movie: Movie, file: URL, png: Data, linked: Bool = false) throws {
        try check()
        var current = try entries()
        let source = linked ? Self.linkedSource : movie.id
        if let index = current.firstIndex(where: { $0.source == source }) {
            let e = current[index]
            if linked {
                guard enabled else { throw PerdeError("Önce Perde kataloğunu yeniden etkinleştir.") }
                let dest = video(e.id)
                let image = thumbnail(e.id)
                let stage = dest.deletingLastPathComponent().appendingPathComponent(".perde-\(UUID()).mov")
                defer { try? fm.removeItem(at: stage) }
                try fm.copyItem(at: file, to: stage)
                try Task.checkCancellation()
                let oldImage = try Data(contentsOf: image)
                try png.write(to: image, options: .atomic)
                // Readers keep the old open file until the next screen saver session.
                guard rename(stage.path, dest.path) == 0 else {
                    try? oldImage.write(to: image, options: .atomic)
                    throw PerdeError("Kilit videosu değiştirilemedi.")
                }
                return
            }
            if fm.fileExists(atPath: video(e.id).path) && fm.fileExists(atPath: thumbnail(e.id).path) {
                try makeData(current).write(to: manifest, options: .atomic)
                if !enabled { try point(to: manifest.path) }
                return
            }
            throw PerdeError("Eksik katalog kaydını kaldırıp videoyu tekrar ekle.")
        }
        let e = Entry(id: UUID(), source: source, name: linked ? Self.linkedTitle : movie.title)
        current.insert(e, at: 0)
        let data = try makeData(current)
        let dest = video(e.id)
        let image = thumbnail(e.id)
        for dir in [dest, image, manifest].map({ $0.deletingLastPathComponent() }) { try Storage.ensure(dir) }
        let old = fm.fileExists(atPath: manifest.path) ? try Data(contentsOf: manifest) : nil
        try fm.copyItem(at: file, to: dest)
        var imageWritten = false
        var manifestWritten = false
        do {
            try png.write(to: image, options: .withoutOverwriting)
            imageWritten = true
            try data.write(to: manifest, options: .atomic)
            manifestWritten = true
            if !enabled { try point(to: manifest.path) }
        } catch {
            if manifestWritten {
                if let old {
                    try? old.write(to: manifest, options: .atomic)
                } else {
                    try? fm.removeItem(at: manifest)
                }
            }
            if imageWritten { try? fm.removeItem(at: image) }
            try? fm.removeItem(at: dest)
            throw error
        }
    }
    private func inUse(_ id: UUID) throws -> Bool {
        let index = base.deletingLastPathComponent().appendingPathComponent("Store/Index.plist")
        if !fm.fileExists(atPath: index.path) { return false }
        let data = try Data(contentsOf: index)
        let idString = id.uuidString
        var raw = id.uuid
        return data.range(of: Data(idString.utf8)) != nil
            || data.range(of: Data(idString.lowercased().utf8)) != nil
            || data.range(of: withUnsafeBytes(of: &raw) { Data($0) }) != nil
    }
    func remove(_ entry: Entry) throws {
        var list = try entries()
        guard let n = list.firstIndex(where: { $0.id == entry.id }) else { return }
        guard try !inUse(entry.id) else {
            throw PerdeError(
                "Bu video kullanılıyor. Önce Sistem Ayarları’ndan başka bir duvar kâğıdı ve ekran koruyucu seç.")
        }
        list.remove(at: n)
        if list.isEmpty {
            if enabled { try point(to: nil) }
            try fm.removeItem(at: manifest)
        } else {
            try makeData(list).write(to: manifest, options: .atomic)
        }
        for file in [video(entry.id), thumbnail(entry.id)] where fm.fileExists(atPath: file.path) {
            try fm.removeItem(at: file)
        }
    }
    @MainActor func refresh() throws {
        guard sandbox == nil else { return }
        // User requested refresh. Only signal the current user's wallpaper service.
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/killall")
        task.arguments = ["-TERM", "-u", NSUserName(), "WallpaperAgent"]
        try task.run()
        task.waitUntilExit()
        if task.terminationStatus != 0 {
            throw PerdeError("Duvar kâğıdı hizmeti yenilenemedi. Oturumu yeniden açmayı dene.")
        }
    }
}
