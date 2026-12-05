import Foundation

package struct ProjectDependencySnapshot: Hashable, Sendable {
    package var checkout: String
    package var files: [String] = []
    package var resolvedFiles: [ProjectDependencyResolvedFile] = []
    package var requirementFiles: [ProjectDependencyRequirementFile] = []
    package var packageManifests: [String: [String]] = [:]
    package var checkoutFolders: [String: String] = [:]
    package var podLock: ProjectDependencyPodLock? = nil
    package var podManifestState: ProjectDependencyPodManifestState = .noLockFile
    package var podfilePath: String? = nil
    package var podfileTargets: [ProjectDependencyPodfileTarget] = []
    package var missingLocalPaths: Set<String> = []
    package var unreadableFiles: [String] = []

    package init(
        checkout: String,
        files: [String] = [],
        resolvedFiles: [ProjectDependencyResolvedFile] = [],
        requirementFiles: [ProjectDependencyRequirementFile] = [],
        packageManifests: [String: [String]] = [:],
        checkoutFolders: [String: String] = [:],
        podLock: ProjectDependencyPodLock? = nil,
        podManifestState: ProjectDependencyPodManifestState = .noLockFile,
        podfilePath: String? = nil,
        podfileTargets: [ProjectDependencyPodfileTarget] = [],
        missingLocalPaths: Set<String> = [],
        unreadableFiles: [String] = []
    ) {
        self.checkout = checkout
        self.files = files
        self.resolvedFiles = resolvedFiles
        self.requirementFiles = requirementFiles
        self.packageManifests = packageManifests
        self.checkoutFolders = checkoutFolders
        self.podLock = podLock
        self.podManifestState = podManifestState
        self.podfilePath = podfilePath
        self.podfileTargets = podfileTargets
        self.missingLocalPaths = missingLocalPaths
        self.unreadableFiles = unreadableFiles
    }

    package var isEmpty: Bool {
        resolvedFiles.isEmpty && requirementFiles.isEmpty && podLock == nil && podfilePath == nil
    }
}
