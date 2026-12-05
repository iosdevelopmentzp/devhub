import SwiftUI

package struct StatusDot: View {
    package let color: Color
    package let isLive: Bool

    private static let side: CGFloat = 7
    private static let pulseOpacities: [Double] = [1, 0.35]

    package init(color: Color) {
        self.init(color: color, isLive: false)
    }

    package init(color: Color, isLive: Bool) {
        self.color = color
        self.isLive = isLive
    }

    package var body: some View {
        if isLive {
            dot
                .phaseAnimator(Self.pulseOpacities) { content, opacity in
                    content.opacity(opacity)
                } animation: { _ in
                    Motion.pulse
                }
        } else {
            dot
        }
    }

    private var dot: some View {
        Circle()
            .fill(color)
            .frame(width: Self.side, height: Self.side)
    }
}

#Preview {
    HStack(spacing: Space.m) {
        StatusDot(color: .green)
        StatusDot(color: .blue, isLive: true)
        StatusDot(color: .red)
    }
    .padding()
}
