import AVFoundation
import SwiftUI

struct Look: Codable, Equatable {
  var fps = 0
  var saturation = 1.0
  var blur = 0.0
  var start = 0.0
  var end = 0.0
  func range(_ duration: Double) -> CMTimeRange {
    let finish = end > 0 ? min(duration, end) : duration
    let begin = max(0, min(start, finish - 0.1))
    return CMTimeRange(
      start: CMTime(seconds: begin, preferredTimescale: 600),
      end: CMTime(seconds: finish, preferredTimescale: 600))
  }
  func composition(_ asset: AVAsset, dim: Double = 0) -> AVVideoComposition? {
    guard fps > 0 || saturation != 1 || blur > 0 || dim > 0 else { return nil }
    let result = AVMutableVideoComposition(
      asset: asset,
      applyingCIFiltersWithHandler: { request in
        var image = request.sourceImage
        let extent = image.extent
        if saturation != 1 || dim > 0 {
          image = image.applyingFilter(
            "CIColorControls",
            parameters: [
              "inputSaturation": saturation, "inputContrast": 1 - dim, "inputBrightness": -dim / 2,
            ])
        }
        if blur > 0 {
          image = image.clampedToExtent().applyingGaussianBlur(sigma: blur).cropped(to: extent)
        }
        request.finish(with: image, context: nil)
      })
    if [15, 24, 30, 60].contains(fps) {
      result.sourceTrackIDForFrameTiming = kCMPersistentTrackID_Invalid
      result.frameDuration = CMTime(value: 1, timescale: Int32(fps))
    }
    return result
  }
}
struct Decor: Codable, Equatable {
  var particles = 0
  var clock = false
  var parallax = false
  var pulse = false
}
struct Options: Codable, Equatable {
  var language = "tr"
  var fps = 0
  var economy = false
  var games = true
  var optimize = false
  var shortcuts = false
  var looks = [String: Look]()
  var decor = Decor()
  var monitors = [String: String]()
  var collections = [String: [String]]()
  var days = [String: String]()
  var rules = [String: String]()
  var latitude = 41.01
  var longitude = 28.98
  var forecast = false
  var downloads = [String: String]()
}
extension Preferences {
  var plus: Options {
    get { extra ?? Options() }
    set { extra = newValue }
  }
  func look(_ movie: Movie, saving: Bool = false) -> Look {
    var value = plus.looks[movie.id] ?? Look()
    value.fps = saving ? 15 : plus.fps
    return value
  }
  func onScreen(_ id: String, fallback: Movie) -> Movie {
    guard let key = plus.monitors[id],
      let movie = (custom + Movie.demos).first(where: { $0.id == key }),
      FileManager.default.isReadableFile(atPath: movie.url.path)
    else { return fallback }
    return movie
  }
  var today: [String]? {
    guard let name = plus.days[String(Calendar.current.component(.weekday, from: Date()))],
      let ids = plus.collections[name], !ids.isEmpty
    else { return nil }
    return ids
  }
}

// All overlay work is suspended while the desktop is covered or paused.
struct Atmosphere: View {
  let style: Decor
  let playing: Bool
  var body: some View {
    ZStack {
      if style.particles > 0 {
        TimelineView(.animation(minimumInterval: 1 / 24, paused: !playing)) { tick in
          Canvas { ctx, size in
            let t = tick.date.timeIntervalSinceReferenceDate
            for i in 1...(style.particles == 3 ? 9 : 135) {
              let n = Double(i)
              let k = (n * 0.618).truncatingRemainder(dividingBy: 1)
              let speed = style.particles == 1 ? 0.7 : 0.075
              let y =
                ((n * 0.434 + t * speed * (0.6 + k)).truncatingRemainder(dividingBy: 1))
                * size.height
              let x = k * size.width + 18 * sin(t * 0.6 + n)
              switch style.particles {
              case 1:
                var p = Path()
                p.move(to: CGPoint(x: x, y: y))
                p.addLine(to: CGPoint(x: x - 4, y: y + 18))
                ctx.stroke(p, with: .color(.white.opacity(0.32)), lineWidth: 1)
              case 2:
                ctx.fill(
                  Path(ellipseIn: CGRect(x: x, y: y, width: 2 + k * 4, height: 2 + k * 4)),
                  with: .color(.white.opacity(0.72)))
              case 3:
                let center = CGPoint(
                  x: k * size.width + 150 * sin(t * 0.14 + n),
                  y: size.height * (0.5 + 0.38 * cos(n)))
                ctx.fill(
                  Path(CGRect(origin: .zero, size: size)),
                  with: .radialGradient(
                    Gradient(colors: [.white.opacity(0.16), .clear]), center: center,
                    startRadius: 0, endRadius: size.width * 0.43))
              default:
                ctx.fill(
                  Path(
                    ellipseIn: CGRect(
                      x: k * size.width, y: size.height * (0.5 + 0.49 * sin(n * 41)), width: 3,
                      height: 3)), with: .color(.white.opacity(0.55 + 0.44 * cos(n + t * 2))))
              }
            }
          }
        }
      }
      if style.clock {
        TimelineView(.everyMinute) { tick in
          VStack {
            Text(tick.date, style: .time).font(.system(size: 76, weight: .thin)).monospacedDigit()
            Text(tick.date, format: .dateTime.weekday(.wide).day().month(.wide)).font(.title2)
          }.foregroundStyle(.white).shadow(radius: 10)
        }
      }
    }.frame(maxWidth: .infinity, maxHeight: .infinity).allowsHitTesting(false)
  }
}

@MainActor final class Motion {
  var music: AVAudioPlayer?
  private var timer: Timer?
  private var overlay: NSHostingView<Atmosphere>?
  private var current = Decor()
  private var live = false
  func configure(_ view: FilmView, _ style: Decor, playing: Bool) {
    guard current != style || playing != live else { return }
    current = style
    live = playing
    timer?.invalidate()
    timer = nil
    if style.clock || style.particles > 0 {
      let root = Atmosphere(style: style, playing: playing)
      if let overlay {
        overlay.rootView = root
      } else {
        let host = NSHostingView(rootView: root)
        host.frame = view.bounds
        host.autoresizingMask = [.width, .height]
        view.addSubview(host)
        overlay = host
      }
    } else {
      overlay?.removeFromSuperview()
      overlay = nil
    }
    view.moveVideo(.identity)
    guard playing && (style.parallax || style.pulse) else { return }
    let timer = Timer(timeInterval: 1 / 30, repeats: true) { [weak view, weak self] _ in
      MainActor.assumeIsolated {
        guard let view, let frame = view.window?.frame else { return }
        let mouse = NSEvent.mouseLocation
        let x = style.parallax ? max(-1, min(1, (mouse.x - frame.midX) * 2 / frame.width)) : 0
        let y = style.parallax ? max(-1, min(1, (mouse.y - frame.midY) * 2 / frame.height)) : 0
        var scale = style.parallax ? 1.045 : 1.0
        if style.pulse, let music = self?.music, music.isPlaying {
          music.updateMeters()
          scale += 0.08 * pow(10, Double(music.averagePower(forChannel: 0)) / 32)
        }
        view.moveVideo(
          CGAffineTransform(translationX: x * frame.width * 0.02, y: y * frame.height * 0.02)
            .scaledBy(x: scale, y: scale))
      }
    }
    self.timer = timer
    RunLoop.main.add(timer, forMode: .common)
  }
  deinit { timer?.invalidate() }
}
