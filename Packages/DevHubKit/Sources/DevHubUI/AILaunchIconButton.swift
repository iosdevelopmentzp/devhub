import SwiftUI

struct AILaunchIconButton: View {
    let label: String
    let state: AILaunchState
    let onPrimary: () -> Void

    @State private var isHovered = false

    private static let dotOffset: CGFloat = 2

    var body: some View {
        Button(action: onPrimary) {
            AILaunchMark(isPulsing: state.isPreparing, isMuted: state.isUnavailable)
                .frame(width: IconButton.side, height: IconButton.side)
                .overlay(alignment: .topTrailing) {
                    if state.hasSession {
                        StatusDot(color: Tint.blue.color)
                            .offset(x: -Self.dotOffset, y: Self.dotOffset)
                    }
                }
                .background(
                    isHovered && state.isInteractive ? Theme.aiSoft : .clear,
                    in: RoundedRectangle(cornerRadius: Radius.small, style: .continuous)
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .animation(Motion.fast, value: isHovered)
        .accessibilityLabel(label)
    }
}
