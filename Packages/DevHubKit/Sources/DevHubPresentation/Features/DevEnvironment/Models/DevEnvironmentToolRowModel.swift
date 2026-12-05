import Foundation
import DevHubDomain
import DevHubUI

struct DevEnvironmentToolRowModel: Identifiable, Equatable {
    let id: String
    var name: String
    var version: String
    var isMissing: Bool
    var origin: TagModel?
    var path: String?
    var fullPath: String?
    var notes: [String]
    var searchText: String

    static let preview = DevEnvironmentToolRowModel(
        id: "python3",
        name: "python3",
        version: "3.13.7",
        isMissing: false,
        origin: TagModel("Homebrew", tint: .orange),
        path: "/opt/homebrew/bin/python3",
        fullPath: "/opt/homebrew/bin/python3",
        notes: ["1 more copy is hidden behind it: /usr/bin/python3"],
        searchText: "python3 /opt/homebrew/bin/python3"
    )
}
