import SwiftUI
import DevHubDomain
import DevHubUI

struct PullRequestDetailsView: View {
    @Environment(\.diffScrollProxy) private var scrollProxy

    let model: PullRequestDetailsModel
    let actions: PullRequestDetailActions

    @State private var width: CGFloat = 0

    static let sideBySideMinimumWidth: CGFloat = 600
    static let contentPadding: CGFloat = Space.gutter
    static let sectionColumnWidth: CGFloat = 760
    private static let skeletonRowCount = 4

    static func isWide(contentWidth: CGFloat) -> Bool {
        contentWidth + 2 * contentPadding >= sideBySideMinimumWidth
    }

    var body: some View {
        Group {
            switch model.content {
            case .loading:
                SkeletonRows(count: Self.skeletonRowCount)
                    .padding(.vertical, Space.s)
            case .failure(let message):
                NoticeBar(message, actionTitle: "Retry", action: actions.retry)
            case .loaded(let loaded):
                loadedContent(loaded)
                    .padding(.horizontal, Self.contentPadding)
                    .padding(.vertical, Space.m)
            }
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
    }

    private var isWide: Bool {
        Self.isWide(contentWidth: width - 2 * Self.contentPadding)
    }

    private var stacksAttention: Bool {
        PullRequestDetailsLayout.stacksAttention(
            width: PullRequestDetailsLayout.columnWidth(forWidth: width, padding: Self.contentPadding, maxColumnWidth: Self.sectionColumnWidth)
        )
    }

    private func loadedContent(_ loaded: PullRequestDetailsModel.Loaded) -> some View {
        VStack(alignment: .leading, spacing: Space.m) {
            VStack(alignment: .leading, spacing: Space.m) {
                VStack(alignment: .leading, spacing: Space.m) {
                    if let attention = loaded.attention {
                        PullRequestDetailsAttentionLine(model: attention, isStacked: stacksAttention) { scroll(to: $0) }
                    }
                    PullRequestDetailsDescriptionCard(description: loaded.description, explain: loaded.explain, actions: actions)
                    PullRequestDetailsReviewCard(lines: loaded.reviewLines, people: loaded.people, actions: actions)
                }
                .id(PullRequestDetailsAnchor.overview.scrollID)
                PullRequestDetailsConversationCard(loaded: loaded, actions: actions)
                    .id(PullRequestDetailsAnchor.conversation.scrollID)
                if loaded.hasChecks {
                    PullRequestDetailsChecksCard(loaded: loaded, actions: actions)
                        .id(PullRequestDetailsAnchor.checks.scrollID)
                }
            }
            .frame(maxWidth: Self.sectionColumnWidth)
            .frame(maxWidth: .infinity)
            PullRequestDetailsFilesCard(loaded: loaded, actions: actions, isWide: isWide)
                .id(PullRequestDetailsAnchor.files.scrollID)
            VStack(alignment: .leading, spacing: 0) {
                ForEach(loaded.files) { file in
                    Color.clear
                        .frame(height: 0)
                        .id(PullRequestFileRowModel.scrollID(file.id))
                    PullRequestFileRow(model: file, actions: actions, isWide: isWide)
                        .equatable()
                }
            }
        }
    }

    private func scroll(to anchor: PullRequestDetailsAnchor) {
        withAnimation(Motion.standard) {
            scrollProxy?.scrollTo(anchor.scrollID, anchor: .top)
        }
    }
}

#Preview {
    ScrollView {
        PullRequestDetailsView(model: .preview, actions: .preview)
    }
    .previewEnvironment()
    .background(Theme.base)
    .frame(width: 720, height: 820)
}
