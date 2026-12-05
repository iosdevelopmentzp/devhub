import SwiftUI
import DevHubDomain
import DevHubUI

struct FeatureTabButton: View {
    @Environment(OpenPullRequestsStore.self) private var openPullRequests
    @Environment(BuildStore.self) private var build
    @Environment(LogsStore.self) private var logs
    @Environment(BranchStatusStore.self) private var branchStatus
    @Environment(AIActivityStore.self) private var aiActivity
    @Environment(\.codeHostWords) private var words

    let item: TabItem
    let isSelected: Bool
    let shortcutIndex: Int
    let showsTitle: Bool
    let hintDetail: String
    let plate: Namespace.ID
    let action: () -> Void

    @State private var isHovered = false

    private static let iconHeight: CGFloat = 18
    private static let plateID = "selectedTabPlate"

    var body: some View {
        Button(action: action) {
            VStack(spacing: Space.xs / 2) {
                Image(systemName: item.systemImage)
                    .font(Typo.title.weight(.regular))
                    .frame(height: Self.iconHeight)
                    .overlay(alignment: .topTrailing) {
                        if let mark {
                            FeatureTabMarkView(mark: mark)
                                .alignmentGuide(.top) { $0[VerticalAlignment.center] }
                                .alignmentGuide(.trailing) { $0[HorizontalAlignment.center] }
                        }
                    }
                if showsTitle {
                    Text(item.title)
                        .font(Typo.micro)
                        .lineLimit(1)
                        .fixedSize()
                }
            }
            .padding(.horizontal, Space.s)
            .padding(.vertical, Space.xs)
            .frame(maxWidth: .infinity)
            .background { plateView }
            .foregroundStyle(isSelected ? Color.accentColor : Color.secondary)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .keyboardShortcut(shortcut)
        .onHover { isHovered = $0 }
        .hint(TabItemMapper.hint(title: item.title, shortcutIndex: shortcutIndex, mark: mark, detail: hintDetail))
    }

    @ViewBuilder
    private var plateView: some View {
        if isSelected {
            RoundedRectangle(cornerRadius: Radius.control, style: .continuous)
                .fill(Theme.accentSoft)
                .matchedGeometryEffect(id: Self.plateID, in: plate)
        } else if isHovered {
            RoundedRectangle(cornerRadius: Radius.control, style: .continuous)
                .fill(Theme.hover)
        }
    }

    private var mark: TabMark? {
        TabItemMapper.mark(for: item.id, sources: markSources, words: words)
    }

    private var markSources: TabMarkSources {
        switch item.id {
        case .feature(.pullRequests):
            TabMarkSources(reviewCount: openPullRequests.reviewCount, isBuildRunning: false, isLogStreamRunning: false)
        case .feature(.simulators):
            TabMarkSources(reviewCount: 0, isBuildRunning: build.isRunning, isLogStreamRunning: false)
        case .feature(.git):
            TabMarkSources(reviewCount: 0, isBuildRunning: false, isLogStreamRunning: false, contextChangedFiles: branchStatus.context.local?.changedFiles ?? 0)
        case .feature(.logs):
            TabMarkSources(reviewCount: 0, isBuildRunning: false, isLogStreamRunning: logs.streams.contains(where: \.isRunning))
        case .feature(.ai):
            TabMarkSources(reviewCount: 0, isBuildRunning: false, isLogStreamRunning: false, aiWorkingCount: aiActivity.workingCount, aiWaitingCount: aiActivity.waitingCount)
        default:
            TabMarkSources(reviewCount: 0, isBuildRunning: false, isLogStreamRunning: false)
        }
    }

    private var shortcut: KeyboardShortcut? {
        guard shortcutIndex <= 9 else { return nil }
        return KeyboardShortcut(KeyEquivalent(Character(String(shortcutIndex))), modifiers: .command)
    }
}

#Preview {
    @Previewable @Namespace var plate
    HStack {
        FeatureTabButton(
            item: TabItem(id: .feature(.git), title: "Git", systemImage: "arrow.triangle.branch", searchPrompt: nil),
            isSelected: true,
            shortcutIndex: 2,
            showsTitle: true,
            hintDetail: FeatureTabBar.moveHint,
            plate: plate
        ) {}
        FeatureTabButton(
            item: TabItem(id: .feature(.pullRequests), title: "Pull Requests", systemImage: "text.bubble", searchPrompt: nil),
            isSelected: false,
            shortcutIndex: 3,
            showsTitle: true,
            hintDetail: FeatureTabBar.moveHint,
            plate: plate
        ) {}
    }
    .padding()
    .previewEnvironment()
}
