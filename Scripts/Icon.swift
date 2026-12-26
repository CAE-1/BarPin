import AppKit

private func gray(_ white: CGFloat, _ alpha: CGFloat = 1) -> NSColor {
    NSColor(white: white, alpha: alpha)
}

private func layer(_ draw: () -> Void) {
    NSGraphicsContext.saveGraphicsState()
    defer { NSGraphicsContext.restoreGraphicsState() }
    draw()
}

private func shadow(_ radius: CGFloat, _ offset: CGFloat, _ opacity: CGFloat) {
    let s = NSShadow()
    s.shadowBlurRadius = radius
    s.shadowOffset = NSSize(width: 0, height: offset)
    s.shadowColor = gray(0, opacity)
    s.set()
}

// A continuously curving edge leaves room for the system's icon shadow.
private func tile() -> NSBezierPath {
    let shape = NSBezierPath()
    let radius: CGFloat = 412
    let k: CGFloat = 4.6
    func coordinate(_ v: CGFloat) -> CGFloat {
        512 + radius * (v < 0 ? -1 : 1) * pow(abs(v), 2 / k)
    }
    for i in 0..<512 {
        let angle = CGFloat(i) * .pi / 256
        let point = NSPoint(x: coordinate(cos(angle)), y: coordinate(sin(angle)))
        if i == 0 { shape.move(to: point) } else { shape.line(to: point) }
    }
    shape.close()
    return shape
}

private func glass(_ scale: CGFloat) {
    let face = tile()
    layer {
        shadow(21 * scale, -15 * scale, 0.3)
        gray(0.06).setFill()
        face.fill()
    }
    NSGradient(colors: [gray(0.36), gray(0.09), gray(0.015), gray(0.08), gray(0.26)])!
        .draw(in: face, angle: 56)
    layer {
        face.addClip()
        let sheen = NSBezierPath()
        sheen.move(to: NSPoint(x: 50, y: 283))
        sheen.curve(to: NSPoint(x: 984, y: 826), controlPoint1: NSPoint(x: 344, y: 633),
                    controlPoint2: NSPoint(x: 798, y: 385))
        sheen.line(to: NSPoint(x: 984, y: 984))
        sheen.line(to: NSPoint(x: 50, y: 984))
        sheen.close()
        NSGradient(colors: [gray(1, 0.03), gray(1, 0.18), gray(1, 0.035), gray(1, 0.24)])!
            .draw(in: sheen, angle: 48)
    }
}

private func render(_ size: Int) throws -> Data {
    // Downsample the silhouette and the pin together to preserve the transparent edge.
    let pixels = max(256, size * 2)
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    layer {
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        let scale = CGFloat(pixels) / 1024
        NSGraphicsContext.current!.cgContext.scaleBy(x: scale, y: scale)
        glass(scale)

        let small = size <= 32
        let pin = BarPinMark.path(compact: small)
        var transform = AffineTransform()
        transform.translate(x: small ? 192 : 235, y: small ? 192 : 208)
        transform.scale(small ? 6.4 : 5.54)
        pin.transform(using: transform)
        layer {
            if !small { shadow(23 * scale, -17 * scale, 0.72) }
            NSColor.white.setFill()
            pin.fill()
        }
        if !small {
            NSGradient(colors: [gray(0.66), gray(0.98), gray(0.82), gray(1), gray(0.92), gray(1)])!
                .draw(in: pin, angle: 70)
            layer {
                pin.addClip()
                pin.lineWidth = 6
                gray(1, 0.74).setStroke()
                pin.stroke()
            }
        }
    }
    let output = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    layer {
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: output)
        let context = NSGraphicsContext.current!.cgContext
        context.interpolationQuality = .high
        context.draw(rep.cgImage!, in: CGRect(x: 0, y: 0, width: size, height: size))
    }
    return output.representation(using: .png, properties: [:])!
}

@main
struct RenderIcon {
    static func main() throws {
        let folder = URL(fileURLWithPath: CommandLine.arguments[1])
        for base in [16, 32, 128, 256, 512] {
            for scale in [1, 2] {
                let file = "icon_\(base)x\(base)" + (scale == 2 ? "@2x" : "") + ".png"
                try render(base * scale).write(to: folder.appendingPathComponent(file))
            }
        }
    }
}
