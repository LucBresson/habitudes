import SwiftUI

struct ProgressRing: View {
    var progress: Double
    var tint: Color
    var lineWidth: CGFloat = 8
    var animated: Bool = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var clamped: Double { min(max(progress, 0), 1) }

    var body: some View {
        ZStack {
            Circle()
                .stroke(tint.opacity(0.16), lineWidth: lineWidth)
            if clamped > 0.001 {
                Circle()
                    .trim(from: 0, to: clamped)
                    .stroke(tint, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
        }
        .animation(animated && !reduceMotion ? .spring(duration: 0.5, bounce: 0.18) : nil, value: clamped)
        .accessibilityHidden(true)
    }
}
