import SwiftUI

struct AILaunchCapsule: View {
    @Environment(\.controlSize) private var controlSize

    let title: String
    let toolName: String?
    let state: AILaunchState
    let onPrimary: () -> Void
    let onOptions: () -> Void

    @State private var isLaunchHovered = false
    @State private var isOptionsHovered = false

    private static let regularHeight: CGFloat = 26
    private static let smallHeight: CGFloat = 22
    private static let gap: CGFloat = 6
    private static let chevronGap: CGFloat = 3
    private static let chevronFont = Font.system(size: 8, weight: .bold)
    private static let dividerOpacity = 0.28
    private static let busyOpacity = 0.45

    var body: some View {
        HStack(spacing: 0) {
            launchPart
            Rectangle()
                .fill(dividerColor)
                .frame(width: 1)
            optionsPart
        }
        .font(font)
        .foregroundStyle(state.isUnavailable ? Color.secondary : Theme.ai)
        .frame(height: height)
        .background(state.isUnavailable ? Theme.subtle : Theme.aiSoft)
        .clipShape(Capsule())
        .animation(Motion.fast, value: isLaunchHovered)
        .animation(Motion.fast, value: isOptionsHovered)
    }

    private var launchPart: some View {
        Button(action: onPrimary) {
            HStack(spacing: Self.gap) {
                if state.hasSession {
                    StatusDot(color: Tint.blue.color)
                } else {
                    AILaunchMark(isPulsing: state.isPreparing, isMuted: state.isUnavailable, font: markFont)
                }
                Text(title)
                    .lineLimit(1)
            }
            .padding(.leading, padding - 1)
            .padding(.trailing, padding)
            .frame(maxHeight: .infinity)
            .background(hoverFill(isLaunchHovered))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isLaunchHovered = $0 }
    }

    private var optionsPart: some View {
        Button(action: onOptions) {
            HStack(spacing: Self.chevronGap) {
                if let toolName {
                    Text(toolName)
                        .fontWeight(.medium)
                        .lineLimit(1)
                }
                Image(systemName: "chevron.down")
                    .font(Self.chevronFont)
            }
            .padding(.horizontal, padding - 1)
            .frame(maxHeight: .infinity)
            .background(hoverFill(isOptionsHovered))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .opacity(state.isPreparing ? Self.busyOpacity : 1)
        .onHover { isOptionsHovered = $0 }
        .accessibilityLabel(toolName ?? "Launch options")
    }

    private var isSmall: Bool {
        controlSize == .small || controlSize == .mini
    }

    private var height: CGFloat {
        isSmall ? Self.smallHeight : Self.regularHeight
    }

    private var padding: CGFloat {
        isSmall ? Space.s : Space.s + 2
    }

    private var font: Font {
        (isSmall ? Typo.meta : Typo.label).weight(.semibold)
    }

    private var markFont: Font {
        isSmall ? Typo.label : Typo.body
    }

    private var dividerColor: Color {
        state.isUnavailable ? Theme.divider : Theme.ai.opacity(Self.dividerOpacity)
    }

    private func hoverFill(_ isHovered: Bool) -> Color {
        isHovered && state.isInteractive ? Theme.aiSoft : .clear
    }
}
