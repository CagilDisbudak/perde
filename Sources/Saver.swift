import Foundation

enum Saver {
    static func create(from source: URL, target: URL) throws {
        let fm = FileManager.default
        let template = Bundle.main.resourceURL!.appendingPathComponent("Perde.saver")
        guard !fm.fileExists(atPath: target.path) else {
            throw PerdeError("Bu klasörde Perde.saver zaten var. Başka bir klasör seç.")
        }
        let tmp = target.deletingLastPathComponent().appendingPathComponent(".perde-\(UUID().uuidString).saver")
        try fm.copyItem(at: template, to: tmp)
        defer { if fm.fileExists(atPath: tmp.path) { try? fm.removeItem(at: tmp) } }
        let resources = tmp.appendingPathComponent("Contents/Resources")
        try Storage.ensure(resources)
        try fm.copyItem(at: source, to: resources.appendingPathComponent("Film.mov"))
        let sign = Process()
        sign.executableURL = URL(fileURLWithPath: "/usr/bin/codesign")
        sign.arguments = ["--force", "--sign", "-", "--timestamp=none", tmp.path]
        try sign.run()
        sign.waitUntilExit()
        guard sign.terminationStatus == 0 else { throw PerdeError("Ekran koruyucu yerel olarak imzalanamadı.") }
        try fm.moveItem(at: tmp, to: target)
    }
}
