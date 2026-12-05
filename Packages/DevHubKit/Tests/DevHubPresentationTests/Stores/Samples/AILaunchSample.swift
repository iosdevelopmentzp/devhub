import Foundation
import DevHubDomain

enum AILaunchSample {
    static let issues = [
        BuildIssue(severity: .error, path: "App/Login.swift", line: 12, column: 3, message: "Cannot find 'user' in scope"),
        BuildIssue(severity: .warning, path: "App/Feed.swift", line: 40, column: 1, message: "Unused value"),
    ]

    static func build(problemKey: String = "build-1", checkout: AILaunchCheckout = .path(ProjectSample.path)) -> AILaunchRequest {
        AILaunchRequest(
            touchpoint: .buildErrors,
            problemKey: problemKey,
            subject: "dev",
            count: 1,
            checkout: checkout,
            facts: .build(scheme: "App", checkoutName: "~/App", issues: issues),
            attachments: [AIAttachment(kind: .buildLog, title: "build log", fileName: "build.log", content: .lines(["CompileSwift", "error: one"]))],
            values: ["scheme": "App", "branch": "dev"]
        )
    }

    static let session = AILaunchRequest(touchpoint: .session, problemKey: "session", subject: "dev", checkout: .path(ProjectSample.path))
}
