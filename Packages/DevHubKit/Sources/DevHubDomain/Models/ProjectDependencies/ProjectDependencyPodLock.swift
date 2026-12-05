import Foundation

package struct ProjectDependencyPodLock: Hashable, Sendable {
    package var path: String
    package var pods: [ProjectDependencyPod]
    package var dependencies: [ProjectDependencyPodRequirement]
    package var specRepositories: [String: String]
    package var externalSources: [String: [String: String]]
    package var checkoutOptions: [String: [String: String]]
    package var cocoaPodsVersion: String?

    package init(
        path: String,
        pods: [ProjectDependencyPod],
        dependencies: [ProjectDependencyPodRequirement],
        specRepositories: [String: String],
        externalSources: [String: [String: String]],
        checkoutOptions: [String: [String: String]],
        cocoaPodsVersion: String?
    ) {
        self.path = path
        self.pods = pods
        self.dependencies = dependencies
        self.specRepositories = specRepositories
        self.externalSources = externalSources
        self.checkoutOptions = checkoutOptions
        self.cocoaPodsVersion = cocoaPodsVersion
    }
}
