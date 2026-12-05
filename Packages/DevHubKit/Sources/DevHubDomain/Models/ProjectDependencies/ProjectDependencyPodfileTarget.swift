import Foundation

package struct ProjectDependencyPodfileTarget: Hashable, Sendable {
    package var name: String
    package var pods: [String]

    package init(name: String, pods: [String]) {
        self.name = name
        self.pods = pods
    }
}
