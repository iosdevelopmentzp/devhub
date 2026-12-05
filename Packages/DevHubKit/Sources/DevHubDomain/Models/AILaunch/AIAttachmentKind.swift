import Foundation

package enum AIAttachmentKind: String, CaseIterable, Hashable, Sendable, Codable {
    case issues
    case buildLog
    case resultBundle
    case testPictures
    case crashReport
    case appLog
    case jobLog
    case failedTests
    case ciArtifacts
    case links
    case diffLines
    case request
    case ticketText
    case output
    case screenshot

    package var isOnByDefault: Bool {
        switch self {
        case .ciArtifacts, .screenshot: false
        default: true
        }
    }

    package var isPartOfFacts: Bool {
        switch self {
        case .issues, .failedTests, .diffLines, .ticketText: true
        default: false
        }
    }

    package var title: String {
        switch self {
        case .issues: "error list"
        case .buildLog: "build log"
        case .resultBundle: "result bundle"
        case .testPictures: "picture of a failed test"
        case .crashReport: "crash report"
        case .appLog: "app log"
        case .jobLog: "job log"
        case .failedTests: "failed tests"
        case .ciArtifacts: "CI artifact"
        case .links: "link"
        case .diffLines: "diff lines"
        case .request: "request and response"
        case .ticketText: "ticket text"
        case .output: "command output"
        case .screenshot: "simulator screenshot"
        }
    }

    package var redactsText: Bool {
        switch self {
        case .buildLog, .crashReport, .appLog, .jobLog, .request, .output: true
        default: false
        }
    }

    package var lineLimit: Int {
        switch self {
        case .buildLog: AIAttachmentPolicy.buildLogLineLimit
        case .appLog: AIAttachmentPolicy.appLogLineLimit
        case .jobLog: AIAttachmentPolicy.jobLogLineLimit
        case .output: AIAttachmentPolicy.outputLineLimit
        default: AIAttachmentPolicy.textFileLineLimit
        }
    }
}
