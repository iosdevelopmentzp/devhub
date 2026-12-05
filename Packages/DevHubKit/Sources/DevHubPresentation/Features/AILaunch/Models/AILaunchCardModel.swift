import Foundation
import DevHubDomain

struct AILaunchCardModel: Equatable {
    var title: String
    var tool: AIProvider
    var runsIn: AILaunchRunsIn
    var terminal: String
    var openTitle: String
    var sessionName: String
    var showsRemoteControl: Bool
    var remoteControl: Bool
    var flagsNote: String?
    var attachments: [AILaunchCardAttachment]
    var factsSummary: String
    var instruction: String
    var instructionTemplate: String
    var instructionSource: String
    var canCustomize: Bool

    static let preview = AILaunchCardModel(
        title: "Fix 3 build errors",
        tool: .claude,
        runsIn: AILaunchRunsIn(name: "feature/ABC-123-short-title", icon: "house", sentence: "⌂ feature/ABC-123-short-title", createsWorktree: false),
        terminal: "cmux",
        openTitle: "Open in cmux",
        sessionName: "Fix build · feature/ABC-123-short-title",
        showsRemoteControl: true,
        remoteControl: false,
        flagsNote: nil,
        attachments: [AILaunchCardAttachment(id: "buildLog:build.log", title: "build log", detail: "1,240 lines · secrets masked", icon: "doc.text", isOn: true)],
        factsSummary: "3 errors, 1 warning",
        instruction: "Make the build of ExampleApp pass in this checkout.",
        instructionTemplate: "Make the build of {scheme} pass in this checkout.",
        instructionSource: "Built in",
        canCustomize: true
    )
}
