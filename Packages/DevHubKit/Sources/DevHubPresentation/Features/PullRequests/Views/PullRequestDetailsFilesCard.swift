import SwiftUI
import DevHubDomain
import DevHubUI

struct PullRequestDetailsFilesCard: View {
    @Environment(\.codeHostWords) private var words
    @Environment(\.diffFontSize) private var diffFontSize

    let loaded: PullRequestDetailsModel.Loaded
    let actions: PullRequestDetailActions
    let isWide: Bool

    var body: some View {
        SectionCard("Files", systemImage: "doc.on.doc", count: "\(loaded.fileCount)", isExpanded: nil) {
            controls
        } content: {
            VStack(alignment: .leading, spacing: Space.s) {
                Text(loaded.filesStatsText)
                    .font(Typo.meta.monospacedDigit())
                    .foregroundStyle(.secondary)
                if loaded.fileGroups.isEmpty == false {
                    groupChips
                }
                if let notice = loaded.reviewNotice {
                    reviewNoticeLine(notice)
                }
                if let suggestion = loaded.hideSuggestion {
                    hideSuggestionLine(suggestion)
                }
            }
        }
    }

    private var controls: some View {
        HStack(spacing: Space.s) {
            if let hiddenFilesTitle = loaded.hiddenFilesTitle {
                Button(hiddenFilesTitle, systemImage: loaded.showsHiddenFiles ? "eye.slash" : "eye", action: actions.toggleHiddenFiles)
                    .buttonStyle(LinkButtonStyle(.accent))
                    .fixedSize()
                    .hint(loaded.hiddenFilesHint)
            }
            if loaded.hasThreadsInDiff {
                threadsMenu
            }
            textSizeControl
            layoutPicker
            IconButton(systemImage: "rectangle.expand.vertical", help: "Expand All: open the diff of every listed file that is not marked as viewed") {
                actions.expandAllFiles(Set(loaded.files.map(\.id)))
            }
            .disabled(loaded.canExpandAllFiles == false)
            IconButton(systemImage: "rectangle.compress.vertical", help: "Collapse All: fold every open diff", action: actions.collapseAllFiles)
                .disabled(loaded.canCollapseAllFiles == false)
        }
    }

    private var threadsMenu: some View {
        Menu {
            Toggle("Show Threads in the Diff", isOn: Binding(get: { loaded.showsThreadsInDiff }, set: { _ in actions.toggleThreadsInDiff() }))
            Divider()
            Button("Open All Threads", systemImage: "text.bubble", action: actions.openAllDiffThreads)
            Button("Fold All Threads", systemImage: "bubble.left", action: actions.foldAllDiffThreads)
        } label: {
            Image(systemName: loaded.showsThreadsInDiff ? "bubble.left.fill" : "bubble.left")
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .fixedSize()
        .hint("Threads in the diff: they show under their line, folded to one line. Hide them all, or open or fold them all.")
    }

    private var textSizeControl: some View {
        HStack(spacing: 0) {
            IconButton(systemImage: "textformat.size.smaller", help: "Smaller diff text (⌘−)") {
                actions.changeDiffFontSize(-1)
            }
            .keyboardShortcut("-", modifiers: .command)
            .disabled(Int(diffFontSize) <= DiffFontSizePolicy.range.lowerBound)
            Button("\(Int(diffFontSize)) pt", action: actions.resetDiffFontSize)
                .buttonStyle(LinkButtonStyle(.secondary))
                .keyboardShortcut("0", modifiers: .command)
                .fixedSize()
                .hint("Text size of every diff in DevHub, saved. Click or press ⌘0 to go back to \(DiffFontSizePolicy.standard) pt.")
            IconButton(systemImage: "textformat.size.larger", help: "Larger diff text (⌘=)") {
                actions.changeDiffFontSize(1)
            }
            .keyboardShortcut("=", modifiers: .command)
            .disabled(Int(diffFontSize) >= DiffFontSizePolicy.range.upperBound)
        }
    }

    private var layoutPicker: some View {
        Picker("Diff layout", selection: Binding(get: { loaded.diffLayout }, set: { actions.setDiffLayout($0) })) {
            ForEach(DiffLayout.allCases) { layout in
                Image(systemName: layout.icon)
                    .tag(layout)
            }
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        .controlSize(.small)
        .fixedSize()
        .disabled(isWide == false)
        .hint(isWide ? "\(DiffLayout.unified.hint). \(DiffLayout.sideBySide.hint). Saved. The button on a file changes only that file." : "Side by side needs \(Int(PullRequestDetailsView.sideBySideMinimumWidth)) points of width. Open the \(words.request) in its window or widen the panel.")
    }

    private var groupChips: some View {
        FlowLayout(spacing: Space.s - 2) {
            ForEach(loaded.fileGroups) { group in
                Button {
                    actions.toggleFileGroup(group.id)
                } label: {
                    Tag(group.title, tint: group.tint.color, systemImage: group.icon)
                        .opacity(group.isHidden ? 0.75 : 1)
                }
                .buttonStyle(.plain)
                .hint(group.hint)
            }
        }
    }

    private func reviewNoticeLine(_ notice: PullRequestDetailsModel.ReviewNotice) -> some View {
        HStack(spacing: Space.s - 2) {
            Image(systemName: notice.icon)
                .font(Typo.meta)
                .foregroundStyle(notice.tint.color)
            Text(notice.text)
                .font(Typo.meta.weight(.medium))
                .foregroundStyle(notice.tint.color)
                .hint(notice.hint)
            if let toggleTitle = notice.toggleTitle {
                Button(toggleTitle, action: actions.toggleOnlyChangedSinceReview)
                    .buttonStyle(LinkButtonStyle(.accent, weight: .medium))
                    .fixedSize()
            }
            Button("Forget", action: actions.forgetReview)
                .buttonStyle(LinkButtonStyle(.secondary))
                .fixedSize()
                .hint("Stop comparing this request with your last review")
        }
    }

    private func hideSuggestionLine(_ suggestion: PullRequestDetailsModel.HideSuggestion) -> some View {
        HStack(spacing: Space.s - 2) {
            Image(systemName: "eye.slash")
                .font(Typo.meta)
                .foregroundStyle(.secondary)
            Text(suggestion.text)
                .font(Typo.meta)
                .foregroundStyle(.secondary)
            Button(suggestion.actionTitle) {
                actions.hideFiles(suggestion.paths)
            }
            .buttonStyle(LinkButtonStyle(.accent, weight: .medium))
            .fixedSize()
            .hint(suggestion.hint)
        }
    }
}

#Preview {
    if case .loaded(let loaded) = PullRequestDetailsModel.preview.content {
        PullRequestDetailsFilesCard(loaded: loaded, actions: .preview, isWide: true)
            .previewEnvironment()
            .padding()
            .frame(width: 640)
    }
}
