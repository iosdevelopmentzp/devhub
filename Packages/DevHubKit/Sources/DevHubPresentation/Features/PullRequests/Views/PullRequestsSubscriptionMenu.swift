import SwiftUI
import DevHubDomain
import DevHubUI

struct PullRequestsSubscriptionMenu: View {
    @Environment(PullRequestSubscriptionsStore.self) private var subscriptions
    @Environment(AppActions.self) private var appActions

    var body: some View {
        let toUnsubscribe = subscriptions.othersToUnsubscribe.count
        let toSubscribe = subscriptions.toSubscribeAgain.count
        Button("Unsubscribe from All by Others (\(toUnsubscribe))", systemImage: "speaker.slash") { appActions.unsubscribeFromOthers() }
            .disabled(toUnsubscribe == 0 || subscriptions.isBulkRunning)
        Button("Subscribe Again (\(toSubscribe))", systemImage: "speaker.wave.2") { appActions.subscribeAgain() }
            .disabled(toSubscribe == 0 || subscriptions.isBulkRunning)
    }
}

#Preview {
    Menu("Notifications") {
        PullRequestsSubscriptionMenu()
    }
    .previewEnvironment()
    .padding()
}
