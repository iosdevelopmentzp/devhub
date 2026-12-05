import Foundation

struct ProjectDependencyDetailsModel: Equatable {
    let dependencyID: String
    var facts: [ProjectDependencyFact]
    var files: [String]
    var paths: [String]
    var pathsNote: String?

    static let preview = ProjectDependencyDetailsModel(
        dependencyID: "swiftPackages:sample-logging",
        facts: [
            ProjectDependencyFact(label: "Rule", value: "set by another package", isMono: false),
            ProjectDependencyFact(label: "Resolved", value: "1.6.1", isMono: true),
            ProjectDependencyFact(label: "Revision", value: "4f2a9c1d7e3b5a6f8c9d0e1f2a3b4c5d6e7f8a9b", isMono: true),
            ProjectDependencyFact(label: "Source", value: "https://github.com/example/sample-logging.git", isMono: true),
        ],
        files: ["ExampleApp.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved"],
        paths: ["Project › sample-networking › sample-logging", "Project › sample-images › sample-logging"],
        pathsNote: nil
    )
}
