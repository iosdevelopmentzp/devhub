import Foundation
import DevHubDomain

enum AILaunchTouchpointText {
    static func toolName(_ tool: AIProvider) -> String {
        switch tool {
        case .claude: "Claude"
        case .copilot: "Copilot"
        }
    }

    static func toolTitle(_ tool: AIProvider) -> String {
        switch tool {
        case .claude: "Claude Code"
        case .copilot: "Copilot CLI"
        }
    }

    static func title(_ touchpoint: AILaunchTouchpoint) -> String {
        switch touchpoint {
        case .buildErrors: "Build errors"
        case .failedTests: "Failed tests"
        case .crash: "Crash"
        case .reviewThreads: "Review threads"
        case .reviewThread: "One review thread"
        case .ciJob: "Failed CI job"
        case .ciChecks: "Failed checks"
        case .conflicts: "Conflicts"
        case .session: "New session"
        case .baseBranchCI: "CI of the base branch"
        case .review: "Review a request"
        case .ticket: "Start a ticket"
        case .logs: "Log lines"
        case .networkRequest: "Network request"
        case .failedCommand: "Failed command"
        }
    }

    static func label(_ touchpoint: AILaunchTouchpoint, count: Int?, tool: AIProvider) -> String {
        let name = toolName(tool)
        switch touchpoint {
        case .buildErrors: return "Fix " + counted(count, "error", "errors")
        case .failedTests: return "Fix " + counted(count, "test", "tests")
        case .crash: return "Fix crash"
        case .reviewThreads: return "Fix " + counted(count, "thread", "threads")
        case .reviewThread: return "Fix this"
        case .ciJob, .baseBranchCI, .logs, .networkRequest, .failedCommand: return "Investigate"
        case .ciChecks: return "Investigate " + counted(count, "job", "jobs")
        case .conflicts: return "Resolve conflicts"
        case .session: return toolTitle(tool)
        case .review: return "Review with " + name
        case .ticket: return "Start with " + name
        }
    }

    static func shortLabel(_ touchpoint: AILaunchTouchpoint, tool: AIProvider) -> String {
        switch touchpoint {
        case .buildErrors, .failedTests, .crash, .reviewThreads, .reviewThread: "Fix"
        case .ciJob, .ciChecks, .baseBranchCI, .logs, .networkRequest, .failedCommand: "Investigate"
        case .conflicts: "Resolve"
        case .session: toolName(tool)
        case .review: "Review"
        case .ticket: "Start"
        }
    }

    static func verb(_ touchpoint: AILaunchTouchpoint) -> String {
        switch touchpoint {
        case .buildErrors, .failedTests, .crash, .reviewThreads, .reviewThread: "Fix"
        case .ciJob, .ciChecks, .baseBranchCI, .logs, .networkRequest, .failedCommand: "Investigate"
        case .conflicts: "Resolve"
        case .session: "Start"
        case .review: "Review"
        case .ticket: "Start"
        }
    }

    static func launchTitle(_ touchpoint: AILaunchTouchpoint, count: Int?) -> String {
        switch touchpoint {
        case .buildErrors: "Fix " + counted(count, "build error", "build errors")
        case .failedTests: "Fix " + counted(count, "failed test", "failed tests")
        case .crash: "Fix the crash"
        case .reviewThreads: "Fix " + counted(count, "review thread", "review threads")
        case .reviewThread: "Fix one review comment"
        case .ciJob: "Investigate the failed job"
        case .ciChecks: "Investigate " + counted(count, "failed job", "failed jobs")
        case .conflicts: "Resolve the conflicts"
        case .session: "New session"
        case .baseBranchCI: "Investigate CI of the base branch"
        case .review: "Review the request"
        case .ticket: "Start work on the ticket"
        case .logs: "Investigate the log"
        case .networkRequest: "Investigate the request"
        case .failedCommand: "Investigate the failed command"
        }
    }

    static func source(_ source: AILaunchPromptSource) -> String {
        switch source {
        case .builtIn: "Built in"
        case .global: "Global"
        case .project: "Project"
        case .user: "Mine"
        }
    }

    static func failureTitle(_ error: any Error) -> String {
        switch error as? AILaunchError {
        case .terminal(let app, _): "Could not open \(app)"
        case .checkout: "Could not find the checkout"
        case .prepare, nil: "Could not prepare the session"
        }
    }

    static func counted(_ count: Int?, _ singular: String, _ plural: String) -> String {
        guard let count else { return plural }
        return "\(count) \(count == 1 ? singular : plural)"
    }
}
