import Foundation
import DevHubDomain
import DevHubUI

struct DevEnvironmentPathRowModel: Identifiable, Equatable {
    let id: Int
    var number: String
    var path: String
    var fullPath: String
    var status: TagModel
    var commands: String?
    var source: String?
    var searchText: String

    static let preview = DevEnvironmentPathRowModel(
        id: 1,
        number: "1",
        path: "/opt/homebrew/bin",
        fullPath: "/opt/homebrew/bin",
        status: TagModel("OK", tint: .green),
        commands: "214 commands",
        source: "added by ~/.zprofile, line 3",
        searchText: "/opt/homebrew/bin"
    )
}
