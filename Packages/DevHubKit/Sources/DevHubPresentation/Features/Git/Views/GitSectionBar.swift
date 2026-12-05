import SwiftUI
import DevHubDomain
import DevHubUI

struct GitSectionBar: View {
    @Environment(GitStore.self) private var git
    @Environment(CommitHistoryStore.self) private var history
    @Environment(GitBranchOwnershipStore.self) private var ownership
    @Environment(GitHiddenFilesStore.self) private var hidden

    var body: some View {
        @Bindable var git = git
        VStack(alignment: .leading, spacing: 0) {
            SegmentedTabs(selection: $git.section, items: GitSectionBarMapper.items(counts), style: .underline)
                .padding(.horizontal, Space.gutter)
                .padding(.top, Space.xs)
            ScreenToolbar {
                leading
            } trailing: {
                TabSearchField()
            }
        }
        .background(Theme.base)
    }

    private var counts: GitSectionBarMapper.Counts {
        GitSectionBarMapper.Counts(
            local: git.state?.localBranches.count ?? 0,
            remote: git.state?.remoteBranches.count ?? 0,
            changed: git.snapshot?.changedFiles ?? 0,
            hidden: hidden.files.count,
            stashed: git.stashes.count
        )
    }

    private var hint: String {
        GitSectionBarMapper.hint(for: git.section, historyScope: history.scope, baseName: git.baseName)
    }

    @ViewBuilder
    private var leading: some View {
        @Bindable var history = history
        @Bindable var ownership = ownership
        if git.section == .history {
            SegmentedTabs(
                selection: $history.scope,
                items: CommitHistoryStore.Scope.allCases.map { SegmentedTabItem(id: $0, title: $0.rawValue) },
                style: .track
            )
            .fixedSize()
            .hint("This branch: the commits that are not in \(git.baseName) yet. All: the last 150 commits.")
        } else if GitSectionBarMapper.hasBranchScope(git.section) {
            SegmentedTabs(
                selection: $ownership.scope,
                items: GitBranchScope.allCases.map { SegmentedTabItem(id: $0, title: $0.title) },
                style: .track
            )
            .fixedSize()
            .hint(GitSectionBarMapper.mineHint(baseRef: ownership.baseRef, emails: ownership.emails, hasEmails: ownership.hasEmails))
            if ownership.scope == .mine {
                sortMenu
                if ownership.isChecking {
                    ProgressView()
                        .controlSize(.mini)
                        .hint("Reading the authors of your branches")
                }
            } else {
                hintText
            }
        } else {
            hintText
        }
    }

    private var hintText: some View {
        Text(hint)
            .font(Typo.meta)
            .foregroundStyle(.secondary)
            .lineLimit(1)
            .hintWhenTruncated(hint)
    }

    private var sortMenu: some View {
        @Bindable var ownership = ownership
        return Menu {
            Picker("Sort", selection: $ownership.sort) {
                ForEach(GitBranchSort.options(isRemote: git.section == .remote), id: \.self) { sort in
                    Text(sort.title).tag(sort)
                }
            }
            .pickerStyle(.inline)
        } label: {
            Label(ownership.sort.effective(isRemote: git.section == .remote).title, systemImage: "arrow.up.arrow.down")
        }
        .menuStyle(.button)
        .fixedSize()
        .hint("Sort the branches")
    }
}

#Preview {
    GitSectionBar()
        .frame(width: 640)
        .previewEnvironment()
}
