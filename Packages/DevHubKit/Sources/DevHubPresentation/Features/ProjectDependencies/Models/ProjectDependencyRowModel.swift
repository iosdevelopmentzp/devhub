import Foundation
import DevHubDomain
import DevHubUI

struct ProjectDependencyRowModel: Identifiable, Equatable {
    let id: String
    let dependencyID: String
    var depth: Int
    var name: String
    var version: String
    var relation: TagModel
    var source: String
    var sourceHint: String
    var attention: TagModel?
    var alsoUnder: TagModel?
    var usedBy: String?
    var isExpandable: Bool
    var isExpanded: Bool
    var isSelected: Bool
    var nameAndVersion: String
    var address: String?
    var repositoryURL: URL?
    var finderPath: String?

    static let preview = ProjectDependencyRowModel(
        id: "swiftPackages:sample-networking",
        dependencyID: "swiftPackages:sample-networking",
        depth: 0,
        name: "sample-networking",
        version: "5.4.2",
        relation: TagModel("direct", tint: .blue, hint: "The project asks for this package itself"),
        source: "github.com/example/sample-networking",
        sourceHint: "https://github.com/example/sample-networking.git",
        attention: TagModel("2 versions", tint: .orange, systemImage: "exclamationmark.triangle.fill", hint: "sample-networking is resolved in 2 versions"),
        alsoUnder: TagModel("also under 1", tint: .secondary, hint: "Also needed by: SharedKit"),
        usedBy: nil,
        isExpandable: true,
        isExpanded: false,
        isSelected: false,
        nameAndVersion: "sample-networking 5.4.2",
        address: "https://github.com/example/sample-networking.git",
        repositoryURL: URL(string: "https://github.com/example/sample-networking"),
        finderPath: "/Users/alex/Library/Developer/Xcode/DerivedData/ExampleApp-abc/SourcePackages/checkouts/sample-networking"
    )
}
