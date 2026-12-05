import Foundation
import DevHubDomain
import DevHubUI

enum HomeSummaryMapper {
    static func model(projectName: String, checkoutPath: String, branch: String?, label: WorkContextLabel, words: CodeHostWords) -> HomeSummaryModel {
        HomeSummaryModel(
            name: projectName,
            path: checkoutPath,
            pathText: ProjectPath(checkoutPath).abbreviated,
            checkoutIcon: label.icon,
            checkoutTint: label.tint,
            checkoutHint: "\(label.hint). Finder, Xcode, Terminal, the AI session and the scripts open it. Click the path to copy it.",
            finderHint: "Open the \(label.target) in Finder",
            xcodeHint: "Open the \(label.target) in Xcode",
            terminalHint: "Open the \(label.target) in Terminal",
            hostHint: "\(words.openTitle): the repository page",
            launchRequest: AILaunchRequestMapper.session(path: checkoutPath, branch: branch)
        )
    }
}
