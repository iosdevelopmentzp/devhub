import Foundation

package protocol AIActivityRepository: Sendable {
    func activities() -> AsyncStream<[AIActivity]>
}
