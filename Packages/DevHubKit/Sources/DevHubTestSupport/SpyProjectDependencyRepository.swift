import DevHubDomain
import Foundation

package final class SpyProjectDependencyRepository: ProjectDependencyRepository, @unchecked Sendable {
    package struct Call: Hashable {
        package let checkout: String
        package let container: String?

        package init(checkout: String, container: String?) {
            self.checkout = checkout
            self.container = container
        }
    }

    private let lock = NSLock()
    private var _calls: [Call] = []
    private var _result = ProjectDependencySnapshot(checkout: "")

    package init() {}

    package var calls: [Call] {
        lock.withLock { _calls }
    }

    package var result: ProjectDependencySnapshot {
        get { lock.withLock { _result } }
        set { lock.withLock { _result = newValue } }
    }

    package func snapshot(checkout: String, container: String?) async -> ProjectDependencySnapshot {
        lock.withLock {
            _calls.append(Call(checkout: checkout, container: container))
            return _result
        }
    }
}
