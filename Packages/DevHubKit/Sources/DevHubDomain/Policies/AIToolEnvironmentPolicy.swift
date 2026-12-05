import Foundation

package enum AIToolEnvironmentPolicy {
    static let sessionVariables: Set<String> = ["CLAUDECODE", "CLAUDE_PID"]
    static let sessionPrefix = "CLAUDE_CODE_"
    static let keptToolVariables: Set<String> = [
        "CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC",
        "CLAUDE_CODE_OAUTH_TOKEN",
        "CLAUDE_CODE_USE_BEDROCK",
        "CLAUDE_CODE_USE_VERTEX",
        "CLAUDE_CODE_USE_FOUNDRY",
        "CLAUDE_CODE_SKIP_BEDROCK_AUTH",
        "CLAUDE_CODE_SKIP_VERTEX_AUTH",
        "CLAUDE_CODE_SKIP_FOUNDRY_AUTH",
    ]

    package static func environment(_ base: [String: String]) -> [String: String] {
        base.filter { isParentSessionVariable($0.key) == false }
    }

    package static func isParentSessionVariable(_ name: String) -> Bool {
        if sessionVariables.contains(name) { return true }
        return name.hasPrefix(sessionPrefix) && keptToolVariables.contains(name) == false
    }
}
