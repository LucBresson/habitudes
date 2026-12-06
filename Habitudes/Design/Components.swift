import SwiftUI

struct IconBadge: View {
    var symbol: String
    var tint: Color
    var size: CGFloat = 40

    @ScaledMetric(relativeTo: .body) private var scaled: CGFloat = 40

    var body: some View {
        let side = size == 40 ? scaled : size
        ZStack {
            Circle().fill(tint.opacity(0.16))
            Image(systemName: symbol)
                .font(.system(size: side * 0.42, weight: .semibold))
                .foregroundStyle(tint)
                .symbolRenderingMode(.monochrome)
        }
        .frame(width: side, height: side)
        .accessibilityHidden(true)
    }
}

struct PressScaleStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(!reduceMotion && configuration.isPressed ? 0.9 : 1)
            .animation(reduceMotion ? nil : .spring(duration: 0.25, bounce: 0.28), value: configuration.isPressed)
    }
}

struct ColumnWidth: ViewModifier {
    var maxWidth: CGFloat = 680

    func body(content: Content) -> some View {
        content
            .frame(maxWidth: maxWidth)
            .frame(maxWidth: .infinity)
    }
}

extension View {
    func columnWidth(_ maxWidth: CGFloat = 680) -> some View {
        modifier(ColumnWidth(maxWidth: maxWidth))
    }

    func cardPadding() -> some View {
        padding(16)
            .background(Color.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}
