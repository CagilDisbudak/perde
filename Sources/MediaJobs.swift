import AVFoundation
import CryptoKit
import SwiftUI
import UniformTypeIdentifiers

enum MediaJobs {
  static func render(_ url: URL, to file: URL, look: Look, dim: Double) async throws {
    let asset = AVURLAsset(url: url)
    let duration = try await asset.load(.duration).seconds
    guard duration.isFinite, duration > 0, duration < 31_536_000,
      let job = AVAssetExportSession(
        asset: asset, presetName: AVAssetExportPresetHEVCHighestQuality)
    else { throw CocoaError(.fileReadUnsupportedScheme) }
    job.outputURL = file
    job.outputFileType = .mov
    job.timeRange = look.range(duration)
    job.videoComposition = look.composition(asset, dim: dim)
    await withTaskCancellationHandler(
      operation: { await job.export() }, onCancel: { job.cancelExport() })
    try Task.checkCancellation()
    guard job.status == .completed else { throw job.error ?? CocoaError(.fileWriteUnknown) }
  }
  static func importMovie(_ url: URL, optimize: Bool) async throws -> Movie {
    guard optimize, url.isFileURL else { return try await Movie.copyFrom(url) }
    let access = url.startAccessingSecurityScopedResource()
    defer { if access { url.stopAccessingSecurityScopedResource() } }
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try Storage.ensure(folder)
    defer { try? FileManager.default.removeItem(at: folder) }
    let target = folder.appendingPathComponent(
      url.deletingPathExtension().lastPathComponent + ".mov")
    let track = try await AVURLAsset(url: url).loadTracks(withMediaType: .video).first
    if let format = try await track?.load(.formatDescriptions).first,
      CMFormatDescriptionGetMediaSubType(format) == kCMVideoCodecType_HEVC
    {
      return try await Movie.copyFrom(url)
    }
    try await render(url, to: target, look: Look(), dim: 0)
    return try await Movie.copyFrom(target)
  }
  static func verify(_ file: URL, id: String) throws {
    let catalog = Storage.bundled.appendingPathComponent("catalog.json")
    let hashes = try JSONDecoder().decode([String: String].self, from: Data(contentsOf: catalog))
    let data = try Data(contentsOf: file, options: .mappedIfSafe)
    guard hashes[id] == SHA256.hash(data: data).map({ String(format: "%02x", $0) }).joined() else {
      throw CocoaError(.fileReadCorruptFile)
    }
  }
  static func download(_ id: String) async throws -> Movie {
    let url = URL(
      string:
        "https://raw.githubusercontent.com/CagilDisbudak/perde/refs/tags/v2.0.0/Packs/\(id).mov")!
    let (file, response) = try await URLSession.shared.download(from: url)
    defer { try? FileManager.default.removeItem(at: file) }
    guard (response as? HTTPURLResponse)?.statusCode == 200 else {
      throw URLError(.badServerResponse)
    }
    try verify(file, id: id)
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try Storage.ensure(folder)
    defer { try? FileManager.default.removeItem(at: folder) }
    let target = folder.appendingPathComponent(id.capitalized + ".mov")
    try FileManager.default.moveItem(at: file, to: target)
    try Task.checkCancellation()
    return try await Movie.copyFrom(target)
  }
}
extension Studio {
  func download(_ id: String) {
    guard busy == nil, persist else { return }
    busy = tr("4K video indiriliyor", "Downloading 4K video")
    work = Task {
      defer { finished() }
      do {
        let movie = try await MediaJobs.download(id)
        var copy = prefs
        copy.custom.insert(movie, at: 0)
        copy.plus.downloads[id] = movie.id
        copy.selected = movie.id
        prefs = copy
        toast(tr("Kitaplığa eklendi", "Added to library"))
      } catch { if !Task.isCancelled { message = error.localizedDescription } }
    }
  }
  func shareDesign() {
    guard busy == nil else { return }
    let panel = NSSavePanel()
    let movie = selected
    panel.nameFieldStringValue = movie.title + " • Perde.mov"
    panel.allowedContentTypes = [.quickTimeMovie]
    guard panel.runModal() == .OK, let target = panel.url, target != movie.url else { return }
    busy = tr("Tasarım dışa aktarılıyor", "Exporting design")
    let look = prefs.look(movie)
    let dim = prefs.dim
    work = Task {
      defer { finished() }
      let temp = FileManager.default.temporaryDirectory.appendingPathComponent(
        UUID().uuidString + ".mov")
      defer { try? FileManager.default.removeItem(at: temp) }
      do {
        try await MediaJobs.render(movie.url, to: temp, look: look, dim: dim)
        try Data(contentsOf: temp, options: .mappedIfSafe).write(to: target, options: .atomic)
        if let view = NSApp.keyWindow?.contentView {
          NSSharingServicePicker(items: [target]).show(
            relativeTo: NSRect(x: view.bounds.midX, y: view.bounds.midY, width: 1, height: 1),
            of: view, preferredEdge: .maxY)
        } else {
          NSWorkspace.shared.activateFileViewerSelecting([target])
        }
      } catch { if !Task.isCancelled { message = error.localizedDescription } }
    }
  }
  func chooseMusic() {
    let panel = NSOpenPanel()
    panel.allowedContentTypes = [.audio]
    guard panel.runModal() == .OK, let url = panel.url else { return }
    do {
      let music = try AVAudioPlayer(contentsOf: url)
      music.numberOfLoops = -1
      music.isMeteringEnabled = true
      music.volume = 0.5
      engine.music = music
      musicTitle = url.lastPathComponent
      prefs.plus.decor.pulse = true
      apply()
    } catch { message = error.localizedDescription }
  }
  func restored(_ data: Data) throws -> Preferences {
    var copy = try JSONDecoder().decode(Preferences.self, from: data)
    let opt = copy.plus
    guard (0...1).contains(copy.volume), (0...1).contains(copy.dim), (0.5...2).contains(copy.rate),
      (0...1440).contains(copy.rotate), [0, 15, 24, 30, 60].contains(opt.fps),
      (-90...90).contains(opt.latitude), (-180...180).contains(opt.longitude),
      (0...4).contains(opt.decor.particles), ["tr", "en"].contains(opt.language),
      opt.looks.values.allSatisfy({
        (0...2).contains($0.saturation) && (0...30).contains($0.blur) && $0.start >= 0
          && $0.end >= 0 && ($0.end == 0 || $0.end > $0.start)
      })
    else { throw CocoaError(.fileReadCorruptFile) }
    copy.custom = prefs.custom
    let ids = Set(movies.map(\.id))
    if !ids.contains(copy.selected) { copy.selected = prefs.selected }
    copy.active = copy.active.flatMap { ids.contains($0) ? $0 : nil }
    copy.pinnedLockID = copy.pinnedLockID.flatMap { ids.contains($0) ? $0 : nil }
    copy.favorites.formIntersection(ids)
    copy.plus.collections = opt.collections.mapValues { $0.filter { ids.contains($0) } }
    copy.plus.forecast = opt.forecast && prefs.plus.forecast
    return copy
  }
  func backup(_ restore: Bool) {
    let panel: NSSavePanel = restore ? NSOpenPanel() : NSSavePanel()
    panel.allowedContentTypes = [.json]
    panel.nameFieldStringValue = "Perde.json"
    guard panel.runModal() == .OK, let url = panel.url else { return }
    do {
      if restore {
        prefs = try restored(Data(contentsOf: url))
      } else {
        var copy = prefs
        copy.custom = []
        try JSONEncoder().encode(copy).write(to: url, options: .atomic)
      }
      toast(tr("İşlem tamamlandı", "Done"))
    } catch { message = error.localizedDescription }
  }
}
