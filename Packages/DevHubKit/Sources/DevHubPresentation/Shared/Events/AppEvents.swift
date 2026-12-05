import Foundation
import DevHubDomain
import DevHubUI

@MainActor
final class AppEvents {
    private var handlers: [(id: UUID, handle: (AppEvent) -> Void)] = []
    private var aiLaunchHandler: ((AILaunchRequest, AILaunchChoice) -> Void)?

    func post(_ event: AppEvent) {
        for handler in handlers {
            handler.handle(event)
        }
    }

    func requestAILaunch(_ request: AILaunchRequest, choice: AILaunchChoice) {
        aiLaunchHandler?(request, choice)
    }

    func handleAILaunchRequests(_ handler: @escaping (AILaunchRequest, AILaunchChoice) -> Void) {
        aiLaunchHandler = handler
    }

    func subscribe(_ handler: @escaping (AppEvent) -> Void) -> SubscriptionToken {
        let id = UUID()
        handlers.append((id, handler))
        return SubscriptionToken { [weak self] in
            guard let self else { return }
            guard let index = handlers.firstIndex(where: { $0.id == id }) else { return }
            handlers.remove(at: index)
        }
    }
}
