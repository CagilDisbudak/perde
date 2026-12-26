import SwiftUI

enum Palette {
  static var english = false
  static var accent = Color(red: 0.51, green: 0.94, blue: 0.88)
  static func update(_ movie: Movie) {
    guard
      let image = NSImage(contentsOf: movie.poster)?.cgImage(
        forProposedRect: nil, context: nil, hints: nil),
      let ctx = CGContext(
        data: nil, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
        space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
      let rgb = ctx.data?.assumingMemoryBound(to: UInt8.self)
    else { return }
    ctx.interpolationQuality = .high
    ctx.draw(image, in: CGRect(x: 0, y: 0, width: 1, height: 1))
    let color = NSColor(
      calibratedRed: CGFloat(rgb[0]) / 255, green: CGFloat(rgb[1]) / 255,
      blue: CGFloat(rgb[2]) / 255, alpha: 1)
    accent = Color(hue: color.hueComponent, saturation: 0.39, brightness: 1)
  }
}
func tr(_ turkish: String, _ english: String) -> String { Palette.english ? english : turkish }
extension View {
  @ViewBuilder func frosted() -> some View {
    if #available(macOS 26, *) {
      glassEffect(.regular, in: Capsule())
    } else {
      background(.ultraThinMaterial, in: Capsule())
    }
  }
}
struct Discover: View {
  @EnvironmentObject var app: Studio
  @Local var category = 0
  var body: some View {
    let names = [
      tr("Tümü", "All"), tr("Doğa", "Nature"), "Anime", "Minimal", tr("Uzay", "Space"),
      tr("Şehir", "City"),
    ]
    let packs = ["vadi", "sakura", "sedef", "titan", "neon"]
    VStack(alignment: .leading, spacing: 18) {
      HStack {
        Picker("", selection: $category) {
          ForEach(names.indices, id: \.self) { i in Text(names[i]).tag(i) }
        }.labelsHidden().pickerStyle(.segmented).frame(width: 460)
        Spacer()
        Text(tr("Ücretsiz   ·   4K HEVC   ·   GitHub", "Free   ·   4K HEVC   ·   GitHub"))
          .foregroundStyle(Color.soft)
      }
      LazyVGrid(columns: [GridItem(.adaptive(minimum: 255), spacing: 15)], spacing: 18) {
        ForEach(packs.indices, id: \.self) { i in
          if category == 0 || category == i + 1 {
            let id = packs[i]
            let local = app.movies.first { $0.id == app.prefs.plus.downloads[id] }
            VStack(spacing: 0) {
              if let image = NSImage(
                contentsOf: Storage.bundled.appendingPathComponent(id + ".jpg"))
              {
                Image(nsImage: image).resizable().aspectRatio(contentMode: .fit)
              }
              HStack {
                VStack(alignment: .leading) {
                  Text(id.capitalized).font(.headline)
                  Text(names[i + 1] + "  ·  8 s").foregroundStyle(Color.soft)
                }
                Spacer()
                Button {
                  if let local {
                    app.select(local)
                    app.page = .library
                  } else {
                    app.download(id)
                  }
                } label: {
                  Label(
                    local == nil ? tr("İndir", "Get") : tr("Aç", "Open"),
                    systemImage: local == nil ? "arrow.down.circle" : "checkmark.circle")
                }.buttonStyle(PerdeButton())
              }.padding(12)
            }.background(Color.tile).clipShape(RoundedRectangle(cornerRadius: 17))
          }
        }
      }
      Link(
        tr("Kendi tasarımını GitHub’da öner ↗", "Contribute a design on GitHub ↗"),
        destination: URL(string: "https://github.com/CagilDisbudak/perde/tree/main/Packs")!)
    }
  }
}
