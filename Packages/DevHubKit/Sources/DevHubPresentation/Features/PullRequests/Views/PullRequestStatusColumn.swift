import SwiftUI
import DevHubUI

struct PullRequestStatusColumn: View {
    @Environment(AppActions.self) private var appActions

    let model: PullRequestStatusColumnModel
    let pipelineURL: URL?

    static let cellSide: CGFloat = 18
    static let conversationWidth: CGFloat = 66
    static let ageWidth: CGFloat = 30
    static let spacing: CGFloat = Space.s
    static let width: CGFloat = cellSide * 2 + conversationWidth + ageWidth + spacing * 3

    var body: some View {
        HStack(spacing: Self.spacing) {
            checks
            review
            conversation
            age
        }
        .frame(width: Self.width, alignment: .trailing)
    }

    @ViewBuilder
    private var checks: some View {
        switch model.checks {
        case .loaded(let ring):
            Button {
                appActions.open(pipelineURL)
            } label: {
                ProgressRing(fraction: ring.fraction, tint: ring.tint.color, size: Self.cellSide, systemImage: ring.systemImage)
                    .symbolEffect(.pulse, isActive: ring.isLive)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .hint(ring.hint)
        case .loading(let hint):
            PullRequestStatusPlate(width: Self.cellSide)
                .hint(hint)
        case .failed(let reason):
            ProgressRing(fraction: 0, tint: .secondary, size: Self.cellSide, systemImage: "exclamationmark")
                .hint(reason)
        }
    }

    @ViewBuilder
    private var review: some View {
        switch model.review {
        case .loaded(let mark):
            icon(mark.systemImage, color: mark.tint.color)
                .hint(mark.hint)
        case .loading(let hint):
            PullRequestStatusPlate(width: Self.cellSide)
                .hint(hint)
        case .failed(let reason):
            icon("exclamationmark.circle", color: .secondary)
                .hint(reason)
        }
    }

    @ViewBuilder
    private var conversation: some View {
        Group {
            switch model.conversation {
            case .loaded(let value):
                HStack(spacing: Space.xs - 1) {
                    Image(systemName: "bubble.left")
                        .font(Typo.micro)
                    Text("\(value.commentCount)")
                        .font(Typo.meta.monospacedDigit())
                    if let openText = value.openText {
                        Text(openText)
                            .font(Typo.meta.weight(.semibold).monospacedDigit())
                            .foregroundStyle(Tint.orange.color)
                    }
                }
                .foregroundStyle(value.commentCount == 0 && value.openThreadCount == 0 ? .tertiary : .secondary)
                .lineLimit(1)
                .fixedSize()
                .hint(value.hint)
            case .loading(let hint):
                PullRequestStatusPlate(width: Self.conversationWidth * 0.6)
                    .hint(hint)
            case .failed(let reason):
                HStack(spacing: Space.xs - 1) {
                    Image(systemName: "bubble.left")
                        .font(Typo.micro)
                    Text("–")
                        .font(Typo.meta)
                }
                .foregroundStyle(.tertiary)
                .hint(reason)
            }
        }
        .frame(width: Self.conversationWidth, alignment: .leading)
    }

    private var age: some View {
        Text(model.ageText ?? "")
            .font(Typo.meta.monospacedDigit())
            .foregroundStyle(.secondary)
            .lineLimit(1)
            .frame(width: Self.ageWidth, alignment: .trailing)
            .hint(model.ageHint)
    }

    private func icon(_ systemImage: String, color: Color) -> some View {
        Image(systemName: systemImage)
            .font(Typo.label.weight(.semibold))
            .foregroundStyle(color)
            .frame(width: Self.cellSide, height: Self.cellSide)
    }
}

private struct PullRequestStatusPlate: View {
    let width: CGFloat

    var body: some View {
        Capsule()
            .fill(Theme.divider)
            .frame(width: width, height: PullRequestStatusColumn.cellSide)
            .overlay {
                Image(systemName: "ellipsis")
                    .font(Typo.micro)
                    .foregroundStyle(.secondary)
            }
    }
}

#Preview {
    VStack(alignment: .trailing, spacing: Space.m) {
        PullRequestStatusColumn(model: .preview, pipelineURL: nil)
        PullRequestStatusColumn(model: .loadingPreview, pipelineURL: nil)
    }
    .padding()
    .previewEnvironment()
}
