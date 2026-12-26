import AVFoundation
import AppKit
import UniformTypeIdentifiers

struct PerdeError: LocalizedError {
    let errorDescription: String?
    init(_ reason: String) { errorDescription = reason }
}

enum Storage {
    static var root = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("Perde", isDirectory: true)
    static var media: URL { root.appendingPathComponent("Videolar", isDirectory: true) }
    static var settings: URL { root.appendingPathComponent("ayarlar.json") }
    static var bundled: URL { Bundle.main.resourceURL!.appendingPathComponent("Media") }
    static func ensure(_ dir: URL) throws {
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    }
}

struct Movie: Identifiable, Codable, Equatable, Sendable {
    let id: String
    let title: String
    let ext: String
    let width: Int
    let height: Int
    let length: Double
    let hasAudio: Bool
    var included: Bool { UUID(uuidString: id) == nil }
    var folder: URL { included ? Storage.bundled : Storage.media }
    var url: URL { folder.appendingPathComponent(id).appendingPathExtension(ext) }
    var poster: URL { folder.appendingPathComponent(id + ".jpg") }
    var runtime: String {
        let s = Int(length.rounded())
        return s >= 3600
            ? String(format: "%d:%02d:%02d", s / 3600, s / 60 % 60, s % 60)
            : String(format: "%d:%02d", s / 60, s % 60)
    }
    var detail: String { "\(width) × \(height)   ·   \(runtime)   ·   \(ext.uppercased())" }

    static let demos = [
        ("kuzey", "Kuzey Işıkları"), ("aksam", "Gün Batımı"), ("ipek", "İpek Dalgaları"), ("yorunge", "Yörünge"),
    ].map {
        Movie(id: $0, title: $1, ext: "mov", width: 1920, height: 1080, length: 12, hasAudio: false)
    }

    static func copyFrom(_ file: URL) async throws -> Movie {
        guard file.isFileURL, ["mov", "mp4", "m4v"].contains(file.pathExtension.lowercased()) else {
            throw PerdeError("MP4, MOV veya M4V biçiminde bir video seç.")
        }
        let access = file.startAccessingSecurityScopedResource()
        defer { if access { file.stopAccessingSecurityScopedResource() } }
        let asset = AVURLAsset(url: file)
        guard try await asset.load(.isPlayable),
            let track = try await asset.loadTracks(withMediaType: .video).first
        else {
            throw PerdeError("Bu video Mac’te oynatılamıyor.")
        }
        let length = try await asset.load(.duration).seconds
        guard length.isFinite, length > 0, length < 31_536_000 else {
            throw PerdeError("Video süresi okunamadı.")
        }
        let (size, matrix) = try await track.load(.naturalSize, .preferredTransform)
        let bounds = CGRect(origin: .zero, size: size).applying(matrix)
        let audio = try await !asset.loadTracks(withMediaType: .audio).isEmpty
        let item = Movie(
            id: UUID().uuidString, title: file.deletingPathExtension().lastPathComponent,
            ext: file.pathExtension.lowercased(), width: Int(bounds.width.rounded()),
            height: Int(bounds.height.rounded()),
            length: length, hasAudio: audio)
        let gen = AVAssetImageGenerator(asset: asset)
        gen.appliesPreferredTrackTransform = true
        gen.maximumSize = CGSize(width: 1280, height: 800)
        let frame = try await gen.image(at: CMTime(seconds: min(1, length * 0.1), preferredTimescale: 600)).image
        guard
            let thumb = NSBitmapImageRep(cgImage: frame).representation(
                using: .jpeg, properties: [.compressionFactor: 0.87])
        else { throw PerdeError("Önizleme oluşturulamadı.") }
        try Storage.ensure(Storage.media)
        try FileManager.default.copyItem(at: file, to: item.url)
        do { try thumb.write(to: item.poster, options: .atomic) } catch {
            try? FileManager.default.removeItem(at: item.url)
            throw error
        }
        return item
    }
}

enum Scale: String, CaseIterable, Codable {
    case fill = "Doldur"
    case fit = "Sığdır"
    case stretch = "Esnet"
    var gravity: AVLayerVideoGravity {
        switch self {
        case .fill: return .resizeAspectFill
        case .fit: return .resizeAspect
        case .stretch: return .resize
        }
    }
}

struct Preferences: Codable, Equatable {
    var extra: Options?
    var custom: [Movie] = []
    var selected = "kuzey"
    var favorites: Set<String> = []
    var active: String?
    var paused = false
    var screen = "all"
    var scale: Scale = .fill
    var rate = 1.0
    var dim = 0.0
    var volume = 0.0
    var pauseBattery = false
    var lowPower = true
    var pauseHidden = true
    // Missing in settings written before 1.3.
    var transitionFrame: Bool?
    // nil follows the library selection. A separate video can be pinned explicitly.
    var pinnedLockID: String?
    var usesTransitionFrame: Bool {
        get { transitionFrame ?? true }
        set { transitionFrame = newValue }
    }
    var rotate = 0
    var shuffle = false
    var favoritesOnly = false

    static func read() throws -> Self {
        guard FileManager.default.fileExists(atPath: Storage.settings.path) else { return Self() }
        let saved = try JSONDecoder().decode(Self.self, from: Data(contentsOf: Storage.settings))
        guard
            saved.custom.allSatisfy({
                !$0.included && ["mov", "m4v", "mp4"].contains($0.ext) && $0.length > 0 && $0.length < 31_536_000
            })
        else {
            throw PerdeError("Kitaplık verileri okunamadı.")
        }
        return saved
    }
    func write() throws {
        try Storage.ensure(Storage.root)
        try JSONEncoder().encode(self).write(to: Storage.settings, options: .atomic)
    }
    func next(after current: String?, direction: Int = 1) -> Movie? {
        let pool = custom + Movie.demos
        let list = (today?.compactMap { id in pool.first { $0.id == id } } ?? pool).filter {
            (!favoritesOnly || favorites.contains($0.id)) && FileManager.default.fileExists(atPath: $0.url.path)
        }
        guard !list.isEmpty else { return nil }
        if shuffle && list.count > 1 { return list.filter { $0.id != current }.randomElement() }
        guard let index = list.firstIndex(where: { $0.id == current }) else { return list.first }
        return list[(index + (direction < 0 ? list.count - 1 : 1)) % list.count]
    }
}
