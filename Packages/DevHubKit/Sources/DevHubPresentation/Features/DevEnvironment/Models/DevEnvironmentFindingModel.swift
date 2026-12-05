import Foundation
import DevHubDomain
import DevHubUI

struct DevEnvironmentFindingModel: Identifiable, Equatable {
    let id: String
    var title: String
    var reason: String
    var action: String
    var command: String?
    var systemImage: String
    var tint: Tint

    static let preview = DevEnvironmentFindingModel(
        id: "homebrewNotInPath",
        title: "Homebrew is not in the terminal PATH",
        reason: "Homebrew is installed in /opt/homebrew/bin, but a new terminal window does not search there.",
        action: "Add this line to ~/.zprofile, then open a new terminal window:",
        command: "eval \"$(/opt/homebrew/bin/brew shellenv)\"",
        systemImage: "exclamationmark.triangle.fill",
        tint: .orange
    )
}
