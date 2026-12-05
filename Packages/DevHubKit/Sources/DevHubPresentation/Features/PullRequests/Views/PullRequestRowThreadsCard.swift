import SwiftUI
import DevHubDomain
import DevHubUI

struct PullRequestRowThreadsCard: View {
    @Environment(PullRequestDetailStore.self) private var detailStore
    @Environment(\.codeHostWords) private var words

    let menu: PullRequestRowThreadsMenu
    let onClose: () -> Void

    var body: some View {
        if let request {
            AILaunchCard(request: request, onClose: onClose)
        } else {
            HStack(spacing: Space.s) {
                if let message {
                    Text(message)
                        .font(Typo.meta)
                        .foregroundStyle(.secondary)
                } else {
                    ProgressView()
                        .controlSize(.small)
                    Text("Reading the threads of \(words.reference(menu.summary.iid))…")
                        .font(Typo.meta)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(Space.m)
            .frame(width: AILaunchCard.width, alignment: .leading)
            .task { await detailStore.load(menu.summary.id) }
        }
    }

    private var request: AILaunchRequest? {
        menu.request ?? PullRequestRowThreadsMenuMapper.launchRequest(for: menu.summary, threads: detailStore.details[menu.summary.id]?.threads, words: words)
    }

    private var message: String? {
        if let error = detailStore.errors[menu.summary.id] {
            return "Cannot read the threads: \(error)"
        }
        guard let threads = detailStore.details[menu.summary.id]?.threads else { return nil }
        return threads.isEmpty ? "\(words.reference(menu.summary.iid)) has no open threads" : nil
    }
}
