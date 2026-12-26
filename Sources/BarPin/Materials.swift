import SwiftUI
import AppKit

extension View {
    @ViewBuilder
    func barGlass(interactive: Bool = true) -> some View {
        #if compiler(>=6.2)
        if #available(macOS 26, *) {
            glassEffect(.regular.interactive(interactive), in: Capsule())
        } else {
            background(.regularMaterial, in: Capsule())
                .overlay(Capsule().strokeBorder(.primary.opacity(0.12)))
        }
        #else
        background(.regularMaterial, in: Capsule())
            .overlay(Capsule().strokeBorder(.primary.opacity(0.12)))
        #endif
    }
}

private struct WindowMaterial: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.blendingMode = .behindWindow
        view.material = .underWindowBackground
        view.state = .active
        return view
    }
    func updateNSView(_ view: NSVisualEffectView, context: Context) {}
}

/// The curved reflections stay still, even when the rule list scrolls.
struct WindowLight: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceTransparency) private var opaque
    @Environment(\.colorSchemeContrast) private var displayContrast

    var body: some View {
        let dark = scheme == .dark
        ZStack {
            if !opaque { WindowMaterial() }
            LinearGradient(colors: dark ? [Color(white: 0.09), Color(white: 0.035), Color(white: 0.15)] :
                            [Color(white: 0.995), Color(white: 0.82), Color(white: 0.955)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
                .opacity(opaque ? 1 : 0.82)
            if !opaque && displayContrast != .increased {
                Canvas { context, size in
                    let w = size.width
                    let origin = CGPoint(x: w * 0.75, y: -40)
                    context.fill(Path(CGRect(origin: .zero, size: size)),
                                 with: .radialGradient(Gradient(colors: [.white.opacity(dark ? 0.35 : 0.95), .clear]),
                                                       center: origin, startRadius: 0, endRadius: 290))
                    for (index, offset) in [CGFloat(-24), 0, 37].enumerated() {
                        let begin = CGPoint(x: -10, y: 177 + offset)
                        var edge = Path()
                        edge.move(to: begin)
                        edge.addCurve(to: CGPoint(x: w + 20, y: -106 + offset * 2),
                                      control1: CGPoint(x: w * 0.52, y: 15 + offset),
                                      control2: CGPoint(x: w * 0.62, y: 220 + offset))
                        var pane = edge
                        pane.addLine(to: CGPoint(x: w + 20, y: size.height))
                        pane.addLine(to: CGPoint(x: -10, y: size.height))
                        pane.closeSubpath()
                        let shade = Color.black.opacity(dark ? 0.54 : 0.16)
                        let highlight = Color.white.opacity(dark ? 0.22 : 0.94)
                        let colors = index == 1 ? [highlight, shade, .clear] : [shade, highlight, .clear]
                        context.fill(pane, with: .linearGradient(Gradient(colors: colors),
                                     startPoint: CGPoint(x: w * 0.63, y: 33 + offset),
                                     endPoint: CGPoint(x: w * 0.74, y: 205 + offset)))
                        context.stroke(edge, with: .linearGradient(
                            Gradient(colors: [.clear, .white.opacity(index == 1 ? 0.97 : 0.53), .clear]),
                            startPoint: CGPoint(x: w * 0.26, y: 0), endPoint: CGPoint(x: w, y: 0)),
                            lineWidth: index == 1 ? 1.4 : 0.8)
                    }
                }
            }
        }.ignoresSafeArea().allowsHitTesting(false).accessibilityHidden(true)
    }
}

struct InkCapsule: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var displayContrast

    var body: some View {
        let dark = scheme == .dark
        Capsule()
            .fill(LinearGradient(colors: dark ? [.white, Color(white: 0.87)] : [Color(white: 0.20), .black],
                                 startPoint: .top, endPoint: .bottom))
            .overlay(Capsule().strokeBorder(LinearGradient(colors: [.white.opacity(0.7), .white.opacity(0.05)],
                                                            startPoint: .top, endPoint: .bottom), lineWidth: 0.8))
            .shadow(color: .black.opacity(0.16), radius: 3, y: 2)
            .shadow(color: .white.opacity(dark && displayContrast != .increased ? 0.14 : 0), radius: 6)
    }
}

struct SpringButton: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.965 : 1)
            .opacity(configuration.isPressed ? 0.78 : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.14), value: configuration.isPressed)
    }
}
