import AppKit

/// Shared silhouette in a 100 × 100 design grid, with the origin at the lower left.
enum BarPinMark {
    static func path(compact: Bool) -> NSBezierPath {
        // At 16 pt the cap is 3 pt tall and the gap stays open by 2 pt.
        let bar = NSRect(x: 0, y: 75, width: 100, height: compact ? 18.75 : 20)
        let mark = NSBezierPath(roundedRect: bar, xRadius: bar.height / 2, yRadius: bar.height / 2)
        let neck: CGFloat = compact ? 62.5 : 64
        let base: CGFloat = compact ? 31.25 : 30
        let stem: CGFloat = compact ? 9.4 : 7.5
        mark.move(to: NSPoint(x: 30, y: neck))
        mark.line(to: NSPoint(x: 70, y: neck))
        mark.curve(to: NSPoint(x: 88, y: base + 6),
                   controlPoint1: NSPoint(x: 70, y: 47), controlPoint2: NSPoint(x: 88, y: 47))
        mark.curve(to: NSPoint(x: 81, y: base),
                   controlPoint1: NSPoint(x: 88, y: base + 2), controlPoint2: NSPoint(x: 85, y: base))
        mark.line(to: NSPoint(x: 50 + stem, y: base))
        mark.line(to: NSPoint(x: 52.5, y: 2))
        mark.curve(to: NSPoint(x: 47.5, y: 2),
                   controlPoint1: NSPoint(x: 52, y: -0.7), controlPoint2: NSPoint(x: 48, y: -0.7))
        mark.line(to: NSPoint(x: 50 - stem, y: base))
        mark.line(to: NSPoint(x: 19, y: base))
        mark.curve(to: NSPoint(x: 12, y: base + 6),
                   controlPoint1: NSPoint(x: 15, y: base), controlPoint2: NSPoint(x: 12, y: base + 2))
        mark.curve(to: NSPoint(x: 30, y: neck),
                   controlPoint1: NSPoint(x: 12, y: 47), controlPoint2: NSPoint(x: 30, y: 47))
        mark.close()
        return mark
    }

    static func menuIcon() -> NSImage {
        let image = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in
            var transform = AffineTransform()
            transform.translate(x: 1, y: 1)
            transform.scale(0.16)
            let pin = path(compact: true)
            pin.transform(using: transform)
            NSColor.black.setFill()
            pin.fill()
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "BarPin"
        return image
    }
}
