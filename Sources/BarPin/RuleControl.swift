import SwiftUI
import BarPinCore

struct RuleControl: View {
    let app: String
    let selection: Rule
    let select: (Rule) -> Void
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorSchemeContrast) private var displayContrast

    var body: some View {
        let index = Rule.allCases.firstIndex(of: selection) ?? 0
        HStack(spacing: 0) {
            ForEach(Rule.allCases, id: \.self) { rule in
                let current = rule == selection
                Button {
                    if !current { select(rule) }
                } label: {
                    Text(rule.label).font(.system(size: 12, weight: current ? .semibold : .medium))
                        .foregroundStyle(current ? (scheme == .dark ? Color.black : .white) : Color.primary)
                        .frame(maxWidth: .infinity).frame(height: 29).contentShape(Capsule())
                }
                .buttonStyle(SpringButton())
                .accessibilityLabel(app + " " + rule.label)
                .accessibilityAddTraits(current ? .isSelected : [])
            }
        }
        .background {
            GeometryReader { geo in
                let width = geo.size.width / CGFloat(Rule.allCases.count)
                InkCapsule().frame(width: width, height: geo.size.height)
                    .offset(x: width * CGFloat(index))
                    .animation(reduceMotion ? nil : .spring(response: 0.29, dampingFraction: 0.86), value: selection)
                    .allowsHitTesting(false)
            }
        }
        .padding(3)
        .background(.primary.opacity(scheme == .dark ? 0.115 : 0.068), in: Capsule())
        .overlay(Capsule().strokeBorder(.primary.opacity(displayContrast == .increased ? 0.48 : 0.065)))
        .frame(width: 264)
        .accessibilityElement(children: .contain)
    }
}
