import SwiftUI
import DevHubDomain
import DevHubUI

struct PullRequestMenuItems: View {
    @Environment(Toaster.self) private var toaster
    @Environment(AppActions.self) private var appActions

    let model: PullRequestRowModel
    let actions: [PullRequestActionModel]
    let onPerform: (PullRequestActionModel.Kind) -> Void
    let onFixThreads: (AIProvider) -> Void
    let onCheckThreads: () -> Void
    let onConfigAction: (ConfigActionItemModel.ID) -> Void

    var body: some View {
        if model.canSwitchBranch {
            Button("Switch to Branch", systemImage: "arrow.triangle.swap") { appActions.switchToBranch(model.sourceBranch) }
        }
        if let path = model.worktreePath {
            Button("Open Worktree in Terminal", systemImage: "terminal") { appActions.openTerminal(at: path) }
            Button("Make Active", systemImage: "scope") { appActions.makeActive(path: path) }
        }
        ForEach(actions) { action in
            Button(action.title, systemImage: action.systemImage) { onPerform(action.id) }
        }
        if let watchTitle = model.watchTitle {
            Button(watchTitle, systemImage: model.watchIcon) { appActions.toggleWatch(iid: model.id) }
        }
        if let subscriptionTitle = model.subscriptionTitle {
            Button(subscriptionTitle, systemImage: model.subscriptionIcon) { appActions.setSubscribed(model.subscribes, iid: model.id) }
        }
        Button("Copy Link", systemImage: "link") {
            guard let url = model.webURL else { return }
            toaster.copy(url.absoluteString, label: model.reference)
        }
        .disabled(model.webURL == nil)
        Button("Copy Link with Title", systemImage: "text.bubble") { toaster.copy(model.linkText, label: "Link with title") }
        Button("Copy Branch Name", systemImage: "doc.on.doc") { toaster.copy(model.sourceBranch) }
        if let threads = model.threadsMenu {
            Divider()
            if let request = threads.request {
                AILaunchMenuItems(request: request, entries: threads.entries, onCheckFirst: onCheckThreads)
            } else {
                ForEach(threads.entries) { entry in
                    Button(entry.title, systemImage: entry.icon) { run(entry) }
                }
            }
        }
        if model.configActions.isEmpty == false {
            Divider()
            ConfigActionMenuItems(items: model.configActions, onRun: onConfigAction)
        }
    }

    private func run(_ entry: AILaunchMenuEntry) {
        switch entry {
        case .launch(let tool, _): onFixThreads(tool)
        case .checkFirst: onCheckThreads()
        case .copyPrompt, .startNewSession, .resumeEarlier, .customize: break
        }
    }
}
