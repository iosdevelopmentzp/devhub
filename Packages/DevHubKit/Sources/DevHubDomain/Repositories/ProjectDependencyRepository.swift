import Foundation

package protocol ProjectDependencyRepository: Sendable {
    func snapshot(checkout: String, container: String?) async -> ProjectDependencySnapshot
}
