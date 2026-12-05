import Foundation
import DevHubDomain

extension MockData {
    package static let projectDependencyCheckout = NSHomeDirectory() + "/Documents/Projects/example-app"

    package static var projectDependencySnapshot: ProjectDependencySnapshot {
        let root = projectDependencyCheckout
        let resolved = root + "/ExampleApp.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved"
        let project = root + "/ExampleApp.xcodeproj/project.pbxproj"
        let checkouts = NSHomeDirectory() + "/Library/Developer/Xcode/DerivedData/ExampleApp-abc/SourcePackages/checkouts"
        let pin = { (name: String, version: String?, branch: String?) in
            ProjectDependencyPin(identity: name, name: nil, location: "https://github.com/example/\(name).git", kind: .remote, version: version, branch: branch, revision: "4f2a9c1d7e3b5a6f8c9d0e1f2a3b4c5d6e7f8a9b")
        }
        return ProjectDependencySnapshot(
            checkout: root,
            files: [resolved, project, root + "/Podfile.lock", root + "/Pods/Manifest.lock", root + "/Podfile"],
            resolvedFiles: [
                ProjectDependencyResolvedFile(path: resolved, format: 3, pins: [
                    pin("sample-networking", "5.4.2", nil),
                    pin("sample-logging", "1.6.1", nil),
                    pin("sample-collections", "1.1.4", nil),
                    pin("sample-images", "7.12.0", nil),
                    pin("sample-analytics", "10.24.0", nil),
                    pin("sample-protobuf", "1.27.0", nil),
                    pin("sample-design", nil, "main"),
                ]),
            ],
            requirementFiles: [
                ProjectDependencyRequirementFile(path: project, origin: .xcodeProject, requirements: [
                    ProjectDependencyRequirement(location: "https://github.com/example/sample-networking.git", kind: .remote, rule: .upToNextMajor("5.0.0")),
                    ProjectDependencyRequirement(location: "https://github.com/example/sample-images.git", kind: .remote, rule: .upToNextMajor("7.10.0")),
                    ProjectDependencyRequirement(location: "https://github.com/example/sample-analytics.git", kind: .remote, rule: .exact("10.24.0")),
                    ProjectDependencyRequirement(location: "https://github.com/example/sample-design.git", kind: .remote, rule: .branch("main")),
                    ProjectDependencyRequirement(location: "../SharedKit", kind: .local, rule: .path("../SharedKit")),
                ], isUnderstood: true),
            ],
            packageManifests: [
                "sample-networking": ["sample-logging", "sample-collections"],
                "sample-logging": [],
                "sample-collections": [],
                "sample-images": ["sample-logging"],
                "sample-analytics": ["sample-protobuf", "sample-logging"],
                "sample-protobuf": [],
                "sample-design": [],
                "sharedkit": ["sample-networking"],
            ],
            checkoutFolders: [
                "sample-networking": checkouts + "/sample-networking",
                "sample-logging": checkouts + "/sample-logging",
                "sample-collections": checkouts + "/sample-collections",
                "sample-images": checkouts + "/sample-images",
                "sample-analytics": checkouts + "/sample-analytics",
                "sample-protobuf": checkouts + "/sample-protobuf",
                "sample-design": checkouts + "/sample-design",
                "sharedkit": NSHomeDirectory() + "/Documents/Projects/SharedKit",
            ],
            podLock: ProjectDependencyPodLock(
                path: root + "/Podfile.lock",
                pods: [
                    ProjectDependencyPod(name: "Sample-Analytics", version: "10.20.0", needs: [ProjectDependencyPodRequirement(name: "SampleUtilities", constraint: "~> 7.11")]),
                    ProjectDependencyPod(name: "SampleUtilities", version: "7.10.0", needs: []),
                    ProjectDependencyPod(name: "SampleCrashReporter", version: "2.3.1", needs: [ProjectDependencyPodRequirement(name: "SampleUtilities", constraint: nil)]),
                ],
                dependencies: [
                    ProjectDependencyPodRequirement(name: "Sample-Analytics", constraint: "~> 10.20"),
                    ProjectDependencyPodRequirement(name: "SampleCrashReporter", constraint: "from `https://github.com/example/sample-crash-reporter.git`, tag `2.3.1`"),
                ],
                specRepositories: ["Sample-Analytics": "trunk", "SampleUtilities": "trunk"],
                externalSources: ["SampleCrashReporter": [":git": "https://github.com/example/sample-crash-reporter.git", ":tag": "2.3.1"]],
                checkoutOptions: ["SampleCrashReporter": [":git": "https://github.com/example/sample-crash-reporter.git", ":tag": "2.3.1"]],
                cocoaPodsVersion: "1.15.2"
            ),
            podManifestState: .outOfSync,
            podfilePath: root + "/Podfile",
            podfileTargets: [ProjectDependencyPodfileTarget(name: "ExampleApp", pods: ["Sample-Analytics", "SampleCrashReporter"])]
        )
    }
}
