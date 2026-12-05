import DevHubDomain
import Foundation

enum ProjectDependencyReportFixture {
    static let checkout = "/Users/alex/Projects/example-app"
    static let resolvedPath = checkout + "/App.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved"
    static let projectPath = checkout + "/App.xcodeproj/project.pbxproj"
    static let lockPath = checkout + "/Podfile.lock"

    static func id(_ key: String) -> String {
        ProjectDependency.id(manager: .swiftPackages, key: key)
    }

    static func pod(_ key: String) -> String {
        ProjectDependency.id(manager: .cocoaPods, key: key)
    }

    static func pin(_ name: String, _ version: String? = "1.0.0", branch: String? = nil) -> ProjectDependencyPin {
        ProjectDependencyPin(identity: name, name: nil, location: "https://github.com/example/\(name).git", kind: .remote, version: version, branch: branch, revision: "abcdef1234567890")
    }

    static func requirement(_ name: String, _ rule: ProjectDependencyRule = .upToNextMajor("1.0.0")) -> ProjectDependencyRequirement {
        ProjectDependencyRequirement(location: "https://github.com/example/\(name).git", kind: .remote, rule: rule)
    }

    static let snapshot = ProjectDependencySnapshot(
        checkout: checkout,
        files: [resolvedPath, projectPath],
        resolvedFiles: [ProjectDependencyResolvedFile(path: resolvedPath, format: 2, pins: [pin("sample-b"), pin("sample-a"), pin("sample-c", "2.1.0"), pin("sample-d", nil, branch: "main")])],
        requirementFiles: [ProjectDependencyRequirementFile(path: projectPath, origin: .xcodeProject, requirements: [requirement("sample-a"), requirement("sample-b")], isUnderstood: true)],
        packageManifests: ["sample-a": ["sample-c"], "sample-b": ["sample-c", "sample-d"], "sample-c": ["sample-d"], "sample-d": []],
        checkoutFolders: ["sample-a": "/dd/checkouts/sample-a"]
    )

    static let pods = ProjectDependencyPodLock(
        path: lockPath,
        pods: [
            ProjectDependencyPod(name: "SamplePod", version: "2.0.0", needs: [ProjectDependencyPodRequirement(name: "SampleCore", constraint: "~> 1.0")]),
            ProjectDependencyPod(name: "SampleCore", version: "1.2.0", needs: []),
        ],
        dependencies: [ProjectDependencyPodRequirement(name: "SamplePod", constraint: "~> 2.0")],
        specRepositories: ["SamplePod": "trunk", "SampleCore": "trunk"],
        externalSources: [:],
        checkoutOptions: [:],
        cocoaPodsVersion: "1.15.2"
    )

    static var report: ProjectDependencyReport {
        ProjectDependencyGraphPolicy.report(snapshot)
    }

    static var withPods: ProjectDependencyReport {
        var value = snapshot
        value.podLock = pods
        value.podManifestState = .inSync
        value.files.append(lockPath)
        return ProjectDependencyGraphPolicy.report(value)
    }

    static var withoutLinks: ProjectDependencyReport {
        var value = snapshot
        value.packageManifests = [:]
        return ProjectDependencyGraphPolicy.report(value)
    }
}
