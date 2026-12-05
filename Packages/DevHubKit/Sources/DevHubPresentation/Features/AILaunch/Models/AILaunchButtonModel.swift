import Foundation
import DevHubDomain
import DevHubUI

struct AILaunchButtonModel: Equatable {
    var label: String
    var shortLabel: String
    var toolName: String
    var state: AILaunchState
    var hint: String
    var menu: [AILaunchMenuEntry]
    var resumes: AILaunchRecord?
    var checksFirst: Bool

    static let preview = AILaunchButtonModel(
        label: "Fix 3 errors",
        shortLabel: "Fix",
        toolName: "Claude",
        state: .ready,
        hint: "Opens Claude Code in cmux, in ⌂ feature/ABC-123-short-title. Sends 3 errors, 1 warning and the build log (1,240 lines). ⌥-click to check or change it first.",
        menu: [.launch(.claude, title: "Fix with Claude Code"), .launch(.copilot, title: "Fix with Copilot CLI"), .checkFirst, .copyPrompt, .customize],
        resumes: nil,
        checksFirst: false
    )
}
