import Foundation
import Testing
import DevHubDomain
@testable import DevHubPresentation

@Suite struct AILaunchCardMapperTests {
    private let settings = AILaunchSettingsPolicy.settings(for: .buildErrors, layers: [], defaults: AILaunchDefaults())
    private let home = AILaunchRunsIn(name: "dev", icon: "house", sentence: "⌂ dev", createsWorktree: false)

    private func make(choice: AILaunchChoice = AILaunchChoice(), settings: AILaunchSettings? = nil) -> AILaunchCardModel {
        AILaunchCardMapper.model(request: AILaunchSample.build(), settings: settings ?? self.settings, choice: choice, terminal: "cmux", runsIn: home, defaultSessionName: "Fix build · dev")
    }

    @Test func theCardShowsEverythingOfTheLaunch() {
        let model = make()

        #expect(model.title == "Fix 1 build error")
        #expect(model.tool == .claude)
        #expect(model.openTitle == "Open in cmux")
        #expect(model.sessionName == "Fix build · dev")
        #expect(model.showsRemoteControl)
        #expect(model.remoteControl == false)
        #expect(model.flagsNote == nil)
        #expect(model.attachments == [AILaunchCardAttachment(id: "buildLog:build.log", title: "build log", detail: "2 lines · secrets masked", icon: "doc.text", isOn: true)])
        #expect(model.factsSummary == "1 error, 1 warning")
        #expect(model.instruction.hasPrefix("Make the build of App pass in this checkout."))
        #expect(model.instructionTemplate == AILaunchTouchpoint.buildErrors.defaultInstruction)
        #expect(model.instructionSource == "Built in")
    }

    @Test func thePromptShowsThePlaceholdersFilledAsTheSessionGetsThem() {
        let thread = ReviewThread(id: "t1", noteID: 1, author: "lee", body: "Rename", createdAt: nil, filePath: "a.swift", line: 3, isOnOldLine: false, replies: [])
        let gitLab = AILaunchRequestMapper.reviewThreads(PullRequestSummaryFixture.open, threads: [thread], reference: "!1842", noun: "merge request")
        let gitHub = AILaunchRequestMapper.reviewThreads(PullRequestSummaryFixture.open, threads: [thread], reference: "#1842", noun: "pull request")
        let settings = AILaunchSettingsPolicy.settings(for: .reviewThreads, layers: [], defaults: AILaunchDefaults())

        let gitLabCard = AILaunchCardMapper.model(request: gitLab, settings: settings, choice: AILaunchChoice(), terminal: "cmux", runsIn: home, defaultSessionName: "Fix threads · !1842")
        let gitHubCard = AILaunchCardMapper.model(request: gitHub, settings: settings, choice: AILaunchChoice(instruction: "Answer {pr} in {session_dir}."), terminal: "cmux", runsIn: home, defaultSessionName: "Fix threads · #1842")

        #expect(gitLabCard.instruction.hasPrefix("Work through the open review threads of !1842 above."))
        #expect(gitLabCard.instruction.contains("{") == false)
        #expect(gitHubCard.instruction == "Answer #1842 in {session_dir}.")
    }

    @Test func saveAsDefaultKeepsThePlaceholdersUnlessTheTextWasEdited() {
        let model = make()

        #expect(AILaunchCardMapper.defaultText(edited: model.instruction, in: model) == AILaunchTouchpoint.buildErrors.defaultInstruction)
        #expect(AILaunchCardMapper.defaultText(edited: "My own text", in: model) == "My own text")
    }

    @Test func copilotHidesRemoteControl() {
        #expect(make(choice: AILaunchChoice(tool: .copilot)).showsRemoteControl == false)
    }

    @Test func aCommandWithoutFlagsSaysWhatIsNotPassed() {
        var plain = settings
        plain.commands[.claude] = #"claude "$(cat {prompt})""#

        let model = make(settings: plain)

        #expect(model.showsRemoteControl == false)
        #expect(model.flagsNote?.contains("{flags}") == true)
    }

    @Test func theChoiceWinsOverTheSettings() {
        let model = make(choice: AILaunchChoice(instruction: "Mine", attachmentIDs: [], remoteControl: true, sessionName: "Custom"))

        #expect(model.instruction == "Mine")
        #expect(model.attachments.map(\.isOn) == [false])
        #expect(model.remoteControl)
        #expect(model.sessionName == "Custom")
    }

    @Test func togglingATickKeepsTheOthers() {
        var model = AILaunchCardModel.preview
        model.attachments.append(AILaunchCardAttachment(id: "links:request", title: "link", detail: "", icon: "link", isOn: false))

        #expect(AILaunchCardMapper.attachmentIDs(toggling: "links:request", isOn: true, in: model) == ["buildLog:build.log", "links:request"])
        #expect(AILaunchCardMapper.attachmentIDs(toggling: "buildLog:build.log", isOn: false, in: model).isEmpty)
    }

    @Test(arguments: [
        (AIAttachment(kind: .resultBundle, title: "result bundle", fileName: "r", content: .file("/r.xcresult")), "link to the bundle", "shippingbox"),
        (AIAttachment(kind: .crashReport, title: "crash report", fileName: "crash.ips", content: .file("/a.ips")), "copy · secrets masked", "exclamationmark.triangle"),
        (AIAttachment(kind: .links, title: "merge request", fileName: "mr", content: .link("https://gitlab.com/example/app/-/merge_requests/1")), "https://gitlab.com/example/app/-/merge_requests/1", "link"),
        (AIAttachment(kind: .ticketText, title: "ticket text", fileName: "t", content: .text("short")), "in the prompt", "doc.text"),
    ])
    func eachAttachmentSaysHowItGoes(attachment: AIAttachment, detail: String, icon: String) {
        let row = AILaunchCardMapper.attachment(for: attachment, isOn: true)

        #expect(row.detail == detail)
        #expect(row.icon == icon)
    }

    @Test func thePreviewModelHasAnAttachment() {
        #expect(AILaunchCardModel.preview.attachments.count == 1)
    }
}
