import Foundation
import DevHubDomain

struct MockScreenStateRepository: ScreenStateRepository {
    func states() -> AsyncStream<ScreenState> {
        AsyncStream { continuation in
            continuation.yield(.active)
            continuation.finish()
        }
    }
}
