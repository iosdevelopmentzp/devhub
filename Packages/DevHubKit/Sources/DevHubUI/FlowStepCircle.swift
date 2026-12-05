import SwiftUI

struct FlowStepCircle: View {
    let look: FlowStepLook
    let style: FlowStepsStyle

    private static let dash: [CGFloat] = [3, 2]

    var body: some View {
        ZStack {
            shape
            if let iconSize = style.iconSize {
                Image(systemName: look.systemImage)
                    .font(.system(size: iconSize, weight: .semibold))
                    .foregroundStyle(iconColor)
            }
        }
        .frame(width: style.circleSide, height: style.circleSide)
    }

    @ViewBuilder
    private var shape: some View {
        switch look.fill {
        case .solid:
            Circle()
                .fill(look.tint.color)
        case .ring:
            Circle()
                .fill(look.tint.color.opacity(0.15))
                .overlay(Circle().strokeBorder(look.tint.color, lineWidth: style.lineWidth))
        case .dashed:
            Circle()
                .strokeBorder(Color.secondary.opacity(0.5), style: StrokeStyle(lineWidth: style.lineWidth * 0.75, dash: Self.dash))
        }
    }

    private var iconColor: Color {
        switch look.fill {
        case .solid: .white
        case .ring: look.tint.color
        case .dashed: .secondary
        }
    }
}
