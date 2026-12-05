import SwiftUI

package struct AILaunchMark: View {
    package let isPulsing: Bool
    package let isMuted: Bool
    package var font: Font = Typo.body

    private static let gradient = LinearGradient(
        colors: [Tint.indigo.color, Tint.pink.color],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    package init(isPulsing: Bool, isMuted: Bool, font: Font = Typo.body) {
        self.isPulsing = isPulsing
        self.isMuted = isMuted
        self.font = font
    }

    package var body: some View {
        Image(systemName: "sparkles")
            .font(font.weight(.semibold))
            .foregroundStyle(style)
            .symbolEffect(.pulse, isActive: isPulsing)
            .accessibilityHidden(true)
    }

    private var style: AnyShapeStyle {
        isMuted ? AnyShapeStyle(Color.secondary) : AnyShapeStyle(Self.gradient)
    }
}

#Preview {
    HStack(spacing: Space.l) {
        AILaunchMark(isPulsing: false, isMuted: false)
        AILaunchMark(isPulsing: true, isMuted: false)
        AILaunchMark(isPulsing: false, isMuted: true)
        AILaunchMark(isPulsing: false, isMuted: false, font: Typo.title)
    }
    .padding(Space.gutter)
}
