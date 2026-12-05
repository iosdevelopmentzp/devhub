import SwiftUI
import DevHubDomain
import DevHubUI

struct BuildSourceMenu: View {
    @Environment(BuildStore.self) private var build
    @Environment(WorktreesStore.self) private var worktrees
    @Environment(ProjectSession.self) private var session
    @Environment(GitStore.self) private var git

    @State private var isPickingBranch = false

    var body: some View {
        let model = model
        HStack(spacing: Space.xs) {
            menu(model)
            if let hint = model.badge.useContextHint {
                Button("Use Context") {
                    build.useContext()
                }
                .buttonStyle(LinkButtonStyle(.accent, weight: .medium))
                .fixedSize()
                .hint(hint)
            }
        }
    }

    private var model: BuildSourceMenuModel {
        BuildSourceMenuMapper.model(
            source: build.source,
            resolution: build.sourceResolution,
            context: build.contextResolution,
            worktrees: worktrees.worktrees,
            mainCheckoutPath: worktrees.mainCheckoutPath,
            projectName: session.selectedProject.name
        )
    }

    private func menu(_ model: BuildSourceMenuModel) -> some View {
        Menu {
            Button(model.useContextTitle, systemImage: "scope") {
                build.useContext()
            }
            .disabled(model.canUseContext == false)
            Section(model.pinTitle) {
                if let main = model.main {
                    Button(main.title, systemImage: main.icon) {
                        build.pin(worktreeID: main.path)
                    }
                }
            }
            if model.worktrees.isEmpty == false {
                Section(model.worktreesTitle) {
                    ForEach(model.worktrees) { worktree in
                        Button(worktree.title, systemImage: worktree.icon) {
                            build.pin(worktreeID: worktree.path)
                        }
                    }
                }
            }
            Divider()
            Button(model.otherBranchTitle, systemImage: "arrow.triangle.branch") {
                isPickingBranch = true
            }
        } label: {
            CheckoutBadge(model: model.badge)
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .hint(model.badge.hint)
        .popover(isPresented: $isPickingBranch, arrowEdge: .bottom) {
            BranchPicker { name in
                build.pin(branch: name)
                isPickingBranch = false
            }
            .environment(git)
        }
    }
}

#Preview {
    BuildSourceMenu()
        .padding()
        .previewEnvironment()
}
