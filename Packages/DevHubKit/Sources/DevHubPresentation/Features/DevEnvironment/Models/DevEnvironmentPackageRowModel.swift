import Foundation

struct DevEnvironmentPackageRowModel: Identifiable, Equatable {
    let id: String
    var name: String
    var version: String
    var summary: String?
    var upgradeCommand: String?
    var searchText: String

    static let preview = DevEnvironmentPackageRowModel(
        id: "gh",
        name: "gh",
        version: "2.80.0 → 2.81.0",
        summary: "GitHub command-line tool",
        upgradeCommand: "brew upgrade gh",
        searchText: "gh GitHub command-line tool"
    )
}
