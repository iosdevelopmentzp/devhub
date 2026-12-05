import Foundation

struct DevEnvironmentHomebrewModel: Equatable {
    var summary: String
    var outdated: [DevEnvironmentPackageRowModel]?
    var outdatedText: String?
    var onRequest: [DevEnvironmentPackageRowModel]
    var dependencies: [DevEnvironmentPackageRowModel]
    var casks: [DevEnvironmentPackageRowModel]
    var count: String

    static let preview = DevEnvironmentHomebrewModel(
        summary: "Homebrew 4.6.3 in /opt/homebrew",
        outdated: [.preview],
        outdatedText: "1 package has a newer version",
        onRequest: [.preview],
        dependencies: [],
        casks: [],
        count: "1"
    )
}
