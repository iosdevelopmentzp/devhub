import Foundation
import DevHubDomain

struct MockAIActivityRepository: AIActivityRepository {
    func activities() -> AsyncStream<[AIActivity]> {
        AsyncStream { continuation in
            continuation.yield(MockData.aiActivities)
            continuation.finish()
        }
    }
}
