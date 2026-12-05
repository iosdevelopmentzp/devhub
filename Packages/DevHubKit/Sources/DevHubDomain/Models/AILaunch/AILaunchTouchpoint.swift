import Foundation

package enum AILaunchTouchpoint: String, CaseIterable, Hashable, Sendable, Codable {
    case buildErrors
    case failedTests
    case crash
    case reviewThreads
    case reviewThread
    case ciJob
    case ciChecks
    case conflicts
    case session
    case baseBranchCI
    case review
    case ticket
    case logs
    case networkRequest
    case failedCommand

    package var priority: Int {
        switch self {
        case .baseBranchCI, .review, .ticket, .logs, .networkRequest, .failedCommand: 2
        default: 1
        }
    }

    package var sessionLabel: String {
        switch self {
        case .buildErrors: "Fix build"
        case .failedTests: "Fix tests"
        case .crash: "Fix crash"
        case .reviewThreads: "Fix threads"
        case .reviewThread: "Fix thread"
        case .ciJob, .ciChecks: "Investigate"
        case .conflicts: "Resolve conflicts"
        case .session: "Session"
        case .baseBranchCI: "Investigate CI"
        case .review: "Review"
        case .ticket: "Ticket"
        case .logs: "Investigate logs"
        case .networkRequest: "Investigate request"
        case .failedCommand: "Investigate command"
        }
    }

    package var defaultInstruction: String {
        switch self {
        case .buildErrors:
            "Make the build of {scheme} pass in this checkout. Fix the errors above. Change a warning only when it is part of an error. Keep each change small and in the style of the code around it. Build again to check. At the end, list each error with one line: what you changed."
        case .failedTests:
            "Make the failed tests above pass in this checkout. Fix the code under test first. Change a test only when the test itself is wrong, and say why. Run the failed tests again to check. At the end, list each test with one line: what you changed, or why you did not."
        case .crash:
            "Find the cause of this crash in this checkout. Start at the first frame marked (app) and read the attached report. Fix it with a small change, and add a test when the code allows it. At the end, say what caused the crash and what you changed."
        case .reviewThreads:
            "Work through the open review threads of {pr} above. Fix each point in this branch with a small change. When a point is wrong or needs a decision, do not change the code; write down why. Build and run the tests. At the end, give one reply line per thread. Do not post anything to the host."
        case .reviewThread:
            "Handle this one review comment on {file}:{line} of {pr}. Fix it with a small change, or explain why no change is needed. At the end, give me one reply line for the thread. Do not post it."
        case .ciJob:
            "The CI job {job} of {pr} failed at the step \"{step}\". Read the attached log and find the cause. When the cause is in this branch, fix it and run the same check here. When it is a flaky test or a problem of the CI service, do not change code; say what you found and what to run again."
        case .ciChecks:
            "The checks of {pr} failed. The failed jobs and their logs are listed above. Find the cause of each. Fix what this branch broke and run the same checks here. For a flaky test or a problem of the CI service, do not change code; say what to run again."
        case .conflicts:
            "A {operation} of {branch} onto {base_branch} stopped on conflicts in the files above. Resolve each conflict so that both changes keep their purpose. Do not continue the {operation}, do not commit and do not push. At the end, list each file with one line on how you resolved it."
        case .session:
            ""
        case .baseBranchCI:
            "CI of {base_branch} failed in {job} at commit {commit}. Find the cause from the attached log. Do not change code yet. Tell me whether my branch {branch} is affected and what the smallest fix is."
        case .review:
            "Help me review {pr}: {pr_title}. Read the diff from {base_branch} to HEAD in this checkout. List risky places, missing tests and questions for the author, each with file and line. Do not change files and do not post anything."
        case .ticket:
            "I start work on {ticket}: {ticket_title}. Read the description and the comments above, then look at the code. Propose a short plan with the files to change. Do not change files until I agree."
        case .logs:
            "These log lines come from {bundle_id} on {simulator_name}. Find what goes wrong and where in the code it starts. Do not change files until you have told me the cause."
        case .networkRequest:
            "The request {method} {path} ended with {status}. The attached file has the request and the response. Find the code that sends it and say why it fails. Do not change files until you have told me the cause."
        case .failedCommand:
            "The command above failed with exit code {exit_code} in {cwd}. Find the cause and fix it. Ask before a command that removes files or rewrites git history."
        }
    }

    package var attachmentKinds: [AIAttachmentKind] {
        switch self {
        case .buildErrors: [.issues, .buildLog]
        case .failedTests: [.failedTests, .issues, .resultBundle, .testPictures, .buildLog]
        case .crash: [.crashReport, .appLog, .screenshot]
        case .reviewThreads, .reviewThread: [.diffLines, .links]
        case .ciJob: [.jobLog, .failedTests, .links, .ciArtifacts]
        case .ciChecks: [.jobLog, .failedTests, .links]
        case .conflicts, .session: []
        case .baseBranchCI: [.jobLog, .links]
        case .review: [.links]
        case .ticket: [.ticketText, .links]
        case .logs: [.appLog, .screenshot]
        case .networkRequest: [.request, .appLog, .screenshot]
        case .failedCommand: [.output]
        }
    }
}
