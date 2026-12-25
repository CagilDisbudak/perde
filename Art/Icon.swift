import AppKit

let dest = URL(fileURLWithPath: CommandLine.arguments[1])
try FileManager.default.createDirectory(at: dest, withIntermediateDirectories: true)
func color(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: r, green: g, blue: b, alpha: a)
}
for n in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let w = n * scale
        let ctx = CGContext(
            data: nil, width: w, height: w, bitsPerComponent: 8, bytesPerRow: w * 4,
            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )!
        ctx.scaleBy(x: CGFloat(w) / 1024, y: CGFloat(w) / 1024)
        let box = CGRect(x: 94, y: 94, width: 836, height: 836)
        let mask = CGPath(roundedRect: box, cornerWidth: 191, cornerHeight: 191, transform: nil)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -16), blur: 23, color: color(0, 0, 0, 0.34))
        ctx.addPath(mask)
        ctx.fillPath()
        ctx.restoreGState()
        ctx.addPath(mask)
        ctx.clip()
        func gradient(_ col: [CGColor], _ a: CGPoint, _ b: CGPoint) {
            ctx.drawLinearGradient(
                CGGradient(
                    colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: col as CFArray, locations: nil)!,
                start: a, end: b, options: [.drawsAfterEndLocation, .drawsBeforeStartLocation])
        }
        gradient(
            [color(.init(0.07), 0.10, 0.31), color(0.13, 0.33, 0.74), color(0.18, 0.99, 0.91)],
            CGPoint(x: 570, y: 955), CGPoint(x: 180, y: 190))
        for i in 0...2 {
            ctx.saveGState()
            let y = CGFloat(500 - i * 130)
            ctx.move(to: CGPoint(x: 60, y: y + 55))
            ctx.addCurve(
                to: CGPoint(x: 944, y: y + 224), control1: CGPoint(x: 625, y: y - 310),
                control2: CGPoint(x: 640, y: y + 178))
            ctx.addLine(to: CGPoint(x: 950, y: 0))
            ctx.addLine(to: .zero)
            ctx.closePath()
            ctx.clip()
            let hues = [
                [color(0.47, 1, 0.94), color(0.03, 0.58, 0.88), color(0.14, 0.16, 0.58)],
                [color(0.27, 0.93, 1), color(0.19, 0.34, 0.91), color(0.39, 0.15, 0.8)],
                [color(0.5, 0.68, 1), color(0.27, 0.17, 0.79), color(0.07, 0.07, 0.34)],
            ]
            gradient(hues[i], CGPoint(x: 706, y: y + 235), CGPoint(x: 836, y: 60))
            ctx.restoreGState()
        }
        ctx.addPath(mask)
        ctx.setStrokeColor(color(1, 1, 1, 0.25))
        ctx.setLineWidth(11)
        ctx.strokePath()
        ctx.move(to: CGPoint(x: 393, y: 695))
        ctx.addQuadCurve(to: CGPoint(x: 451, y: 726), control: CGPoint(x: 395, y: 755))
        ctx.addLine(to: CGPoint(x: 698, y: 575))
        ctx.addQuadCurve(to: CGPoint(x: 698, y: 503), control: CGPoint(x: 753, y: 541))
        ctx.addLine(to: CGPoint(x: 451, y: 353))
        ctx.addQuadCurve(to: CGPoint(x: 393, y: 390), control: CGPoint(x: 393, y: 321))
        ctx.closePath()
        ctx.setShadow(offset: CGSize(width: 0, height: -18), blur: 48, color: color(0.01, 0.09, 0.38, 0.46))
        ctx.setFillColor(color(1, 1, 1, 0.97))
        ctx.fillPath()
        let png = NSBitmapImageRep(cgImage: ctx.makeImage()!).representation(using: .png, properties: [:])!
        try png.write(to: dest.appendingPathComponent("icon_\(n)x\(n)" + (scale == 2 ? "@2x" : "") + ".png"))
    }
}
