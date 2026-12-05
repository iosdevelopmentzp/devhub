import SwiftUI
import DevHubDomain
import DevHubUI

struct PullRequestsToolbarViewMenu: View {
    @Environment(PullRequestsStore.self) private var pullRequests
    @Environment(PullRequestSubscriptionsStore.self) private var subscriptions
    @Environment(\.codeHostWords) private var words

    let showsLabel: Bool

    var body: some View {
        Group {
            if showsLabel {
                Menu {
                    content
                } label: {
                    label
                }
            } else {
                Menu {
                    content
                } label: {
                    label
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
            }
        }
        .fixedSize()
        .hint("How the list looks. \(PullRequestListStyle.allCases.map { "\($0.title): \($0.hint)." }.joined(separator: " ")) Notifications of \(words.hostTitle): unsubscribe from every open \(words.request) by other people, or subscribe again to the ones DevHub unsubscribed. Your own \(words.requests) stay as they are.")
    }

    @ViewBuilder
    private var content: some View {
        @Bindable var pullRequests = pullRequests
        Picker("View", selection: $pullRequests.listStyle) {
            ForEach(PullRequestListStyle.allCases, id: \.self) { style in
                Text(style.title).tag(style)
            }
        }
        .pickerStyle(.inline)
        Divider()
        PullRequestsSubscriptionMenu()
    }

    @ViewBuilder
    private var label: some View {
        if subscriptions.isBulkRunning {
            ProgressView()
                .controlSize(.mini)
        } else if showsLabel {
            Label("View", systemImage: "rectangle.grid.1x2")
        } else {
            Image(systemName: "rectangle.grid.1x2")
        }
    }
}

#Preview {
    PullRequestsToolbarViewMenu(showsLabel: true)
        .previewEnvironment()
        .padding()
}
