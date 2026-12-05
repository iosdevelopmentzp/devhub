import SwiftUI
import DevHubDomain
import DevHubUI

struct WorktreesToolbar: View {
    @Environment(WorktreesStore.self) private var worktrees
    @Environment(BuildStore.self) private var build

    @Binding var isConfirmingClean: Bool
    @Binding var isCreating: Bool

    @State private var branchName = ""
    @State private var isSubmitting = false
    @FocusState private var isBranchFieldFocused: Bool

    private static let branchFieldMinWidth: CGFloat = 160
    private static let branchFieldMaxWidth: CGFloat = 280

    private var finished: [Worktree] {
        worktrees.finishedWorktrees(excluding: build.sourceWorktreeID)
    }

    var body: some View {
        VStack(spacing: 0) {
            toolbar
            if isConfirmingClean {
                confirmClean
                    .padding(.horizontal, Space.gutter)
                    .padding(.bottom, Space.s)
                    .contentColumn()
            }
            if isCreating {
                newWorktreeForm
                    .padding(.horizontal, Space.gutter)
                    .padding(.bottom, Space.s)
                    .contentColumn()
            }
        }
        .background(Theme.base)
    }

    private var toolbar: some View {
        ViewThatFits(in: .horizontal) {
            ScreenToolbar {
                facts
            } trailing: {
                buttons
                filter
                newButton
            }
            ScreenToolbar {
                facts
            } trailing: {
                filter
            } actions: {
                buttons
                newButton
            }
        }
        .contentColumn()
    }

    @ViewBuilder
    private var facts: some View {
        Text(CountText.invariant(worktrees.worktrees.count, "worktrees"))
            .font(Typo.meta)
            .foregroundStyle(.secondary)
            .fixedSize()
        PlainTag("base \(worktrees.baseBranch)", systemImage: "arrow.triangle.branch")
            .hint("New worktrees branch from \(worktrees.baseBranch). Merged means merged into it.")
        if worktrees.linkedDerivedDataSize > 0 {
            PlainTag("DerivedData \(ByteFormat.text(worktrees.linkedDerivedDataSize))", systemImage: "internaldrive")
                .hint("Total DerivedData of linked worktrees. The main checkout is not counted.")
        }
    }

    private var filter: some View {
        TabSearchField()
            .toolbarFilterWidth()
    }

    @ViewBuilder
    private var buttons: some View {
        if worktrees.isFetching || worktrees.isLoading {
            ProgressView()
                .controlSize(.mini)
        }
        Button("Fetch", systemImage: "arrow.down.circle") {
            worktrees.fetchAndRefresh()
        }
        .fixedSize()
        .hint("git fetch --prune \(worktrees.gitSettings.remote), then re-read merged and remote-deleted branches")
        .disabled(worktrees.isFetching)
        if worktrees.missingCount > 0 {
            Button("Prune \(worktrees.missingCount)", systemImage: "scissors") {
                worktrees.prune()
            }
            .fixedSize()
            .hint("git worktree prune: forget worktrees whose folder is gone")
        }
        Button("Clean Finished (\(finished.count))…", systemImage: "sparkles") {
            isCreating = false
            isConfirmingClean = true
        }
        .fixedSize()
        .disabled(finished.isEmpty)
    }

    private var newButton: some View {
        Button("New…", systemImage: "plus") {
            isConfirmingClean = false
            isCreating = true
            isBranchFieldFocused = true
        }
        .fixedSize()
        .hint("Create a worktree for a new or an existing branch")
    }

    private var confirmClean: some View {
        InlineConfirmation(
            "Remove \(CountText.invariant(finished.count, "finished worktrees")), their local branches and \(ByteFormat.text(worktrees.derivedDataSize(of: finished))) of DerivedData?",
            confirmTitle: "Remove",
            confirmRole: nil,
            systemImage: "sparkles",
            tint: .purple,
            titleFont: .caption.weight(.medium),
            onCancel: { isConfirmingClean = false },
            onConfirm: {
                isConfirmingClean = false
                worktrees.clean(finished)
            },
            details: {
                Text(finished.map(\.displayName).joined(separator: ", "))
                    .font(.caption2.monospaced())
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                Text("Only clean, unlocked worktrees count. Worktrees with uncommitted changes and the build source stay.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            },
            extra: { EmptyView() }
        )
    }

    private var location: WorktreeLocationModel {
        WorktreeLocationMapper.model(for: worktrees.location, branch: branchName, remote: worktrees.gitSettings.remote, root: worktrees.projectRoot)
    }

    private var newWorktreeForm: some View {
        SectionCard("New worktree", systemImage: "plus.square.on.square") {
            VStack(alignment: .leading, spacing: Space.s) {
                newWorktreeFields
                locationLine
            }
        }
    }

    private var locationLine: some View {
        HStack(spacing: Space.s - 2) {
            Image(systemName: "folder")
                .font(Typo.meta)
                .foregroundStyle(.secondary)
            Text(location.path)
                .font(Typo.mono)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .truncationMode(.middle)
                .hint(location.hint)
            if location.canKeepInside {
                Button("Keep Inside the Project") {
                    worktrees.keepInsideProject()
                }
                .buttonStyle(LinkButtonStyle(.accent, weight: .medium))
                .fixedSize()
                .disabled(worktrees.isMovingInside)
                .hint(location.keepInsideHint)
            }
            if worktrees.isMovingInside {
                ProgressView()
                    .controlSize(.mini)
            }
            Spacer(minLength: 0)
        }
    }

    private var newWorktreeFields: some View {
        HStack(spacing: Space.s) {
            Image(systemName: "arrow.triangle.branch")
                .foregroundStyle(Tint.blue.color)
            TextField("Branch, e.g. ABC-2600-newFeature", text: $branchName)
                .textFieldStyle(.roundedBorder)
                .font(Typo.mono)
                .frame(minWidth: Self.branchFieldMinWidth, maxWidth: Self.branchFieldMaxWidth)
                .focused($isBranchFieldFocused)
                .onSubmit(create)
            Text("from \(worktrees.baseBranch)")
                .font(Typo.meta)
                .lineLimit(1)
                .foregroundStyle(.secondary)
                .hint("An existing local or remote branch is checked out as is. A new name branches from \(worktrees.baseBranch).")
            Spacer()
            if isSubmitting {
                ProgressView()
                    .controlSize(.mini)
            }
            Button("Cancel") {
                isCreating = false
                branchName = ""
            }
            .fixedSize()
            Button("Create", action: create)
                .buttonStyle(AccentButtonStyle())
                .fixedSize()
                .disabled(branchName.trimmed.isEmpty || isSubmitting)
        }
    }

    private func create() {
        guard branchName.trimmed.isEmpty == false, isSubmitting == false else { return }
        isSubmitting = true
        Task {
            let created = await worktrees.createAndBootstrap(branch: branchName)
            isSubmitting = false
            guard created else { return }
            branchName = ""
            isCreating = false
        }
    }
}
