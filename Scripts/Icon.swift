import AppKit

func render(_ size: Int) throws -> Data {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    defer { NSGraphicsContext.restoreGraphicsState() }
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let scale = CGFloat(size) / 1024
    NSGraphicsContext.current!.cgContext.scaleBy(x: scale, y: scale)
    let tile = NSBezierPath(roundedRect: NSRect(x: 96, y: 96, width: 832, height: 832), xRadius: 192, yRadius: 192)
    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowBlurRadius = 22 * scale
    shadow.shadowOffset = NSSize(width: 0, height: -12 * scale)
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.22)
    shadow.set()
    NSColor.black.setFill()
    tile.fill()
    NSGraphicsContext.restoreGraphicsState()
    func gray(_ white: CGFloat) -> NSColor { NSColor(white: white, alpha: 1) }
    NSGradient(colors: [gray(0.23), gray(0.025), gray(0.07), gray(0.37)])!.draw(in: tile, angle: 66)
    NSGraphicsContext.saveGraphicsState()
    tile.addClip()
    let reflection = NSBezierPath()
    reflection.move(to: NSPoint(x: 50, y: 440))
    reflection.curve(to: NSPoint(x: 974, y: 812),
                     controlPoint1: NSPoint(x: 430, y: 650), controlPoint2: NSPoint(x: 745, y: 430))
    reflection.line(to: NSPoint(x: 974, y: 980))
    reflection.line(to: NSPoint(x: 50, y: 980))
    reflection.close()
    NSGradient(starting: NSColor.white.withAlphaComponent(0.23),
               ending: NSColor.white.withAlphaComponent(0.0))!.draw(in: reflection, angle: 110)
    NSGraphicsContext.restoreGraphicsState()
    NSColor.white.withAlphaComponent(0.45).setStroke()
    tile.lineWidth = 7
    tile.stroke()
    let inset = NSBezierPath(roundedRect: NSRect(x: 111, y: 111, width: 802, height: 802),
                             xRadius: 179, yRadius: 179)
    NSColor.white.withAlphaComponent(0.18).setStroke()
    inset.lineWidth = 4
    inset.stroke()
    NSColor.white.setFill()
    NSBezierPath(roundedRect: NSRect(x: 208, y: 675, width: 608, height: 96),
                 xRadius: 48, yRadius: 48).fill()
    gray(0.13).setFill()
    for x in [648, 718] {
        NSBezierPath(ovalIn: NSRect(x: x, y: 699, width: 48, height: 48)).fill()
    }
    NSColor.white.setFill()
    let pin = NSBezierPath()
    pin.move(to: NSPoint(x: 512, y: 195))
    for p in [(478,361),(335,361),(335,402),(398,466),(413,559),(376,559),
              (376,604),(648,604),(648,559),(611,559),(626,466),(689,402),
              (689,361),(546,361)] {
        pin.line(to: NSPoint(x: p.0, y: p.1))
    }
    pin.close()
    pin.lineJoinStyle = .round
    pin.lineWidth = 18
    NSColor.white.setStroke()
    pin.stroke()
    NSGradient(colors: [gray(0.78), gray(1), gray(0.91), gray(1)])!.draw(in: pin, angle: 62)
    return rep.representation(using: .png, properties: [:])!
}

let folder = URL(fileURLWithPath: CommandLine.arguments[1])
for base in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let file = "icon_\(base)x\(base)" + (scale == 2 ? "@2x" : "") + ".png"
        try render(base * scale).write(to: folder.appendingPathComponent(file))
    }
}
