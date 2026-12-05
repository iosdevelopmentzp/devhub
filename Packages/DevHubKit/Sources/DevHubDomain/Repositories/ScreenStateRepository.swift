import Foundation

package protocol ScreenStateRepository: Sendable {
    func states() -> AsyncStream<ScreenState>
}
