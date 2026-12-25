import AppKit

// Perde, sunset. Draw each representation directly in sRGB.
let dest = URL(fileURLWithPath: CommandLine.arguments[1])
try FileManager.default.createDirectory(at: dest, withIntermediateDirectories: true)
let rgb = CGColorSpace(name: CGColorSpace.sRGB)!
func ink(_ value: Int, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat(value >> 16) / 255, green: CGFloat(value >> 8 & 255) / 255,
            blue: CGFloat(value & 255) / 255, alpha: alpha)
}
func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }

func draw(_ size: Int) -> Data {
    let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: size * 4,
                        space: rgb, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    let scale = CGFloat(size) / 1024
    ctx.scaleBy(x: scale, y: scale)
    ctx.translateBy(x: 0, y: 1024)
    ctx.scaleBy(x: 1, y: -1)
    func gradient(_ colors: [CGColor], _ a: CGPoint, _ b: CGPoint) {
        ctx.drawLinearGradient(CGGradient(colorsSpace: rgb, colors: colors as CFArray, locations: nil)!,
            start: a, end: b, options: [.drawsAfterEndLocation, .drawsBeforeStartLocation])
    }
    func glow(_ color: Int, _ opacity: CGFloat, _ center: CGPoint, _ radius: CGFloat) {
        let colors = [ink(color, opacity), ink(color, 0)]
        ctx.drawRadialGradient(CGGradient(colorsSpace: rgb, colors: colors as CFArray, locations: nil)!,
            startCenter: center, startRadius: 0, endCenter: center, endRadius: radius, options: [])
    }
    let tile = CGMutablePath()
    tile.move(to: point(367, 100))
    tile.addLine(to: point(657, 100))
    tile.addCurve(to: point(924, 367), control1: point(856, 100), control2: point(924, 168))
    tile.addLine(to: point(924, 657))
    tile.addCurve(to: point(657, 924), control1: point(924, 856), control2: point(856, 924))
    tile.addLine(to: point(367, 924))
    tile.addCurve(to: point(100, 657), control1: point(168, 924), control2: point(100, 856))
    tile.addLine(to: point(100, 367))
    tile.addCurve(to: point(367, 100), control1: point(100, 168), control2: point(168, 100))
    tile.closeSubpath()
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -13 * scale), blur: 19 * scale, color: ink(0x13072C, 0.38))
    ctx.addPath(tile)
    ctx.fillPath()
    ctx.restoreGState()
    ctx.addPath(tile)
    ctx.clip()
    gradient([ink(0x4C28B0), ink(0xAF46C4), ink(0xFF6B85), ink(0xFFD56F)], point(340, 60), point(537, 556))
    glow(0xFF813A, 0.84, point(860, 340), 490)
    glow(0xFFE479, 1, point(583, 456), 303)
    glow(0xFFCCE2, 0.4, point(250, 100), 395)

    let sun = CGRect(x: 435, y: 262, width: 292, height: 292)
    ctx.saveGState()
    ctx.addEllipse(in: sun)
    ctx.clip()
    gradient([ink(0xFFFFFF), ink(0xFFF8D2), ink(0xFFDB77)], point(530, 293), point(580, 543))
    ctx.restoreGState()

    // Each ridge gets a narrow rim of reflected light.
    func ridge(_ start: CGFloat, _ curves: [[CGFloat]], _ colors: [Int], _ a: CGPoint, _ b: CGPoint,
               _ highlight: Int) {
        let path = CGMutablePath()
        path.move(to: point(45, start))
        for c in curves {
            path.addCurve(to: point(c[4], c[5]), control1: point(c[0], c[1]), control2: point(c[2], c[3]))
        }
        path.addLine(to: point(975, 980))
        path.addLine(to: point(45, 980))
        path.closeSubpath()
        ctx.saveGState()
        ctx.addPath(path)
        ctx.clip()
        gradient(colors.map { ink($0) }, a, b)
        ctx.setShadow(offset: .zero, blur: 27 * scale, color: ink(highlight, 0.95))
        ctx.setStrokeColor(ink(highlight, 0.65))
        ctx.addPath(path)
        ctx.setLineWidth(7)
        ctx.strokePath()
        ctx.restoreGState()
    }
    ridge(470, [[355, 635, 615, 388, 975, 431]],
          [0xFFA036, 0xF93C63, 0xCA3592], point(702, 427), point(763, 633), 0xFFDA80)
    ridge(318, [[370, 311, 453, 643, 975, 563]],
          [0xFFAF9B, 0xF1357C, 0x9223A7, 0x5B1684], point(90, 327), point(411, 672), 0xFFF0CF)
    ridge(730, [[512, 723, 601, 494, 975, 486]],
          [0xFF808A, 0xF0286E, 0x8A1FA0, 0x451185], point(856, 480), point(955, 806), 0xFFCE98)
    ridge(428, [[314, 438, 399, 648, 688, 668], [822, 682, 909, 627, 975, 602]],
          [0xF490FF, 0xA242E7, 0x5627BD, 0x26096B], point(110, 442), point(357, 812), 0xFFDAFF)
    ridge(793, [[499, 780, 698, 524, 975, 571]],
          [0xFD79CC, 0x922BE1, 0x4321AB, 0x200951], point(834, 542), point(916, 879), 0xFFB6C7)
    ridge(553, [[388, 606, 450, 915, 975, 743]],
          [0x8391FF, 0x5850F4, 0x3222AE, 0x120939], point(106, 569), point(345, 934), 0xCAB5FF)
    ridge(929, [[413, 911, 759, 612, 975, 673]],
          [0x8C7CFF, 0x4A33DB, 0x211075, 0x0F093B], point(794, 655), point(897, 916), 0xE8ADFF)
    glow(0x4280FF, 0.48, point(122, 748), 264)
    ctx.addPath(tile)
    ctx.setLineWidth(10)
    ctx.setStrokeColor(ink(0xFFFFFF, 0.30))
    ctx.strokePath()
    return NSBitmapImageRep(cgImage: ctx.makeImage()!).representation(using: .png, properties: [:])!
}
for n in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let name = "icon_\(n)x\(n)" + (scale == 2 ? "@2x" : "") + ".png"
        try draw(n * scale).write(to: dest.appendingPathComponent(name))
    }
}
