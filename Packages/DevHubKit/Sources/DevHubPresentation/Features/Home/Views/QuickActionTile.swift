import SwiftUI
import DevHubDomain
import DevHubUI

struct QuickActionTile: View {
    let model: QuickActionTileModel
    let perform: () -> Void

    @State private var isHovered = false

    private static let height: CGFloat = 44

    var body: some View {
        Button(action: perform) {
            HStack(spacing: Space.s) {
                IconTile(systemImage: model.systemImage, tint: model.tint.color, size: 28)
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: Space.xs) {
                        Text(model.title)
                            .font(Typo.rowTitle)
                            .lineLimit(1)
                            .hintWhenTruncated(model.title)
                        if model.isAI {
                            AILaunchMark(isPulsing: false, isMuted: model.isEnabled == false, font: Typo.meta)
                                .hint(ScriptRowMapper.aiMarkHint)
                        }
                    }
                    if model.subtitle.isEmpty == false {
                        Text(model.subtitle)
                            .font(Typo.meta)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .hintWhenTruncated(model.subtitle)
                    }
                }
                Spacer(minLength: 0)
                if model.isRunning {
                    ProgressView()
                        .controlSize(.mini)
                }
            }
            .padding(.horizontal, Space.s)
            .frame(height: Self.height)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(CardBackground())
            .overlay {
                if isHovered {
                    RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                        .fill(Theme.hover)
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .disabled(model.isEnabled == false)
    }
}

#Preview {
    QuickActionTile(model: .preview) {}
        .frame(width: 180)
        .padding()
}
