import Foundation
@testable import DevHubDomain

enum AILaunchFixture {
    static let issues = [
        BuildIssue(severity: .error, path: "App/Login.swift", line: 12, column: 3, message: "Cannot find 'user' in scope"),
        BuildIssue(severity: .warning, path: "App/Feed.swift", line: 40, column: 1, message: "Unused value"),
    ]

    static func request(
        touchpoint: AILaunchTouchpoint = .buildErrors,
        checkout: AILaunchCheckout = .path("/repo"),
        attachments: [AIAttachment] = [AIAttachment(kind: .buildLog, title: "build log", fileName: "build.log", content: .lines(["line 1", "token=abc", "line 3"]))]
    ) -> AILaunchRequest {
        AILaunchRequest(
            touchpoint: touchpoint,
            problemKey: "key-1",
            subject: "feature/ABC-123-short-title",
            count: 1,
            checkout: checkout,
            facts: .build(scheme: "ExampleApp", checkoutName: "~/repo", issues: issues),
            attachments: attachments,
            values: ["scheme": "ExampleApp", "branch": "feature/ABC-123-short-title"]
        )
    }

    static func plan(
        request: AILaunchRequest = request(),
        tool: AIProvider = .claude,
        template: String = AILaunchCommandPolicy.defaultClaudeCommand,
        remoteControl: Bool = false
    ) -> AILaunchPlan {
        AILaunchPlan(
            request: request,
            projectPath: "/Users/me/Projects/example-app",
            tool: tool,
            commandTemplate: template,
            instruction: request.touchpoint.defaultInstruction,
            context: .full,
            attachments: request.attachments,
            omittedFacts: [],
            remoteControl: remoteControl,
            sessionName: "Fix build · feature/ABC-123-short-title",
            sessionID: "11111111-2222-3333-4444-555555555555",
            terminalApp: "cmux",
            folderName: "2026-12-05-101500-buildErrors-111111",
            startedAt: Date(timeIntervalSince1970: 1_000)
        )
    }

    static func layer(_ layer: ConfigLayer, ai: AIConfig? = nil, files: [String: String] = [:]) -> AILaunchLayerConfig {
        AILaunchLayerConfig(layer: layer, ai: ai, promptFiles: files)
    }
}
