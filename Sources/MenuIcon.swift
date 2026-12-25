import AppKit

enum MenuIcon {
    /// Draw in points so the menu bar can scale and tint the same artwork on every screen.
    static func sunset() -> NSImage {
        let image = NSImage(size: NSSize(width: 19, height: 17), flipped: false) { _ in
            NSColor.black.set()
            NSBezierPath(ovalIn: NSRect(x: 8.2, y: 9.7, width: 5.8, height: 5.8)).fill()
            let hills = NSBezierPath()
            hills.move(to: NSPoint(x: 1.4, y: 11.2))
            hills.curve(to: NSPoint(x: 9.7, y: 7.0), controlPoint1: NSPoint(x: 4.8, y: 11.1),
                        controlPoint2: NSPoint(x: 6.7, y: 8.2))
            hills.move(to: NSPoint(x: 17.6, y: 9.1))
            hills.curve(to: NSPoint(x: 1.4, y: 2.2), controlPoint1: NSPoint(x: 12, y: 9.2),
                        controlPoint2: NSPoint(x: 6.7, y: 2.5))
            hills.move(to: NSPoint(x: 8.5, y: 2.0))
            hills.curve(to: NSPoint(x: 17.6, y: 5.5), controlPoint1: NSPoint(x: 11.2, y: 3.3),
                        controlPoint2: NSPoint(x: 14.8, y: 5.6))
            hills.move(to: NSPoint(x: 1.4, y: 7.6))
            hills.line(to: NSPoint(x: 4.3, y: 6.2))
            hills.lineWidth = 1.85
            hills.lineCapStyle = .round
            hills.stroke()
            return true
        }
        image.isTemplate = true
        return image
    }
}
