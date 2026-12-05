import DevHubDomain
import Foundation

enum ProjectDependencySnapshotFixture {
    static let resolvedPath = "/p/App.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved"
    static let projectPath = "/p/App.xcodeproj/project.pbxproj"
    static let lockPath = "/p/Podfile.lock"

    static func pin(_ name: String, _ version: String? = "1.0.0", branch: String? = nil, revision: String? = "abc1234def", location: String? = nil) -> ProjectDependencyPin {
        ProjectDependencyPin(identity: name, name: nil, location: location ?? "https://github.com/example/\(name).git", kind: .remote, version: version, branch: branch, revision: revision)
    }

    static func requirement(_ name: String, _ rule: ProjectDependencyRule = .upToNextMajor("1.0.0")) -> ProjectDependencyRequirement {
        ProjectDependencyRequirement(location: "https://github.com/example/\(name).git", kind: .remote, rule: rule)
    }

    static func resolved(_ pins: [ProjectDependencyPin], path: String = resolvedPath) -> ProjectDependencyResolvedFile {
        ProjectDependencyResolvedFile(path: path, format: 2, pins: pins)
    }

    static func project(_ requirements: [ProjectDependencyRequirement], isUnderstood: Bool = true) -> ProjectDependencyRequirementFile {
        ProjectDependencyRequirementFile(path: projectPath, origin: .xcodeProject, requirements: requirements, isUnderstood: isUnderstood)
    }

    static func lock(pods: [ProjectDependencyPod], dependencies: [ProjectDependencyPodRequirement], externalSources: [String: [String: String]] = [:]) -> ProjectDependencyPodLock {
        ProjectDependencyPodLock(path: lockPath, pods: pods, dependencies: dependencies, specRepositories: Dictionary(pods.map { (ProjectDependencyPodRequirement(name: $0.name, constraint: nil).rootName, "trunk") }, uniquingKeysWith: { first, _ in first }), externalSources: externalSources, checkoutOptions: [:], cocoaPodsVersion: "1.15.2")
    }

    static let tree = ProjectDependencySnapshot(
        checkout: "/p",
        resolvedFiles: [resolved([pin("sample-a"), pin("sample-b"), pin("sample-c"), pin("sample-d")])],
        requirementFiles: [project([requirement("sample-a"), requirement("sample-b")])],
        packageManifests: ["sample-a": ["sample-c"], "sample-b": ["sample-c", "sample-d"], "sample-c": ["sample-d"], "sample-d": []],
        checkoutFolders: ["sample-a": "/dd/checkouts/sample-a"]
    )
}
