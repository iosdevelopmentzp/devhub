import Foundation
import DevHubDomain

enum AITextPlaceText {
    static let footer = "Full context: Claude Code also loads your global skills, hooks, plugins and MCP servers. Off: DevHub starts claude without them. The setup of the project still loads, and the answer comes faster. A session in a terminal always has your full setup."

    static func fullContextTitle(for place: AITextPlace) -> String {
        switch place {
        case .commitMessage: "Full context for Write with AI in the commit box"
        case .newRequest: "Full context for Write with AI in a new request"
        case .explain: "Full context for Explain"
        }
    }
}
