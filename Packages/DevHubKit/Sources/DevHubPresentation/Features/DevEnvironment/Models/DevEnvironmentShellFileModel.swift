import Foundation
import DevHubDomain
import DevHubUI

struct DevEnvironmentShellFileModel: Identifiable, Equatable {
    let id: String
    var path: String
    var fullPath: String
    var timing: String
    var status: TagModel?
    var lines: [DevEnvironmentShellLineModel]
    var emptyText: String?
    var canOpen: Bool

    static let preview = DevEnvironmentShellFileModel(
        id: "/Users/alex/.zprofile",
        path: "~/.zprofile",
        fullPath: "/Users/alex/.zprofile",
        timing: "Read when a new terminal window opens",
        status: nil,
        lines: [DevEnvironmentShellLineModel(id: 3, number: "3", text: "eval \"$(/opt/homebrew/bin/brew shellenv)\"")],
        emptyText: nil,
        canOpen: true
    )
}
