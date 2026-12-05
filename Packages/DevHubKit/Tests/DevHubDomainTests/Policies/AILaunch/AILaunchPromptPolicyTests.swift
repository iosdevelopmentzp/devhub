import Foundation
import Testing
@testable import DevHubDomain

@Suite struct AILaunchPromptPolicyTests {
    private let facts = AILaunchFactsText(text: "# Facts", blocks: ["errors": "- e1"])

    @Test func aFullPromptHasFactsInstructionAndAttachmentsInThisOrder() {
        let prompt = AILaunchPromptPolicy.prompt(facts: facts, instruction: "Fix {scheme}.", attachments: "- `/s/build.log`: build log", context: .full, values: ["scheme": "App"])

        #expect(prompt.text == "# Facts\n\n## What to do\n\nFix App.\n\n## Attachments\n\n- `/s/build.log`: build log\n")
        #expect(prompt.unknownPlaceholders.isEmpty)
    }

    @Test func contextNoneSendsOnlyTheTextWithItsPlaceholders() {
        let prompt = AILaunchPromptPolicy.prompt(facts: facts, instruction: "/fix-build\n{errors}\n{attachments}", attachments: "- link", context: .none, values: [:])

        #expect(prompt.text == "/fix-build\n- e1\n- link\n")
    }

    @Test func anUnknownPlaceholderStaysAndIsReported() {
        let prompt = AILaunchPromptPolicy.prompt(facts: facts, instruction: "Look at {ticket} and {json: 1}.", attachments: "", context: .full, values: [:])

        #expect(prompt.text.contains("Look at {ticket} and {json: 1}."))
        #expect(prompt.unknownPlaceholders == ["ticket"])
    }

    @Test func theAttachmentListNamesEveryFileWithItsSize() {
        let log = AIAttachmentPlan(attachment: AIAttachment(kind: .buildLog, title: "build log", fileName: "build.log", content: .lines([])), delivery: .textFile(lines: ["a"], total: 1_240))
        let link = AIAttachmentPlan(attachment: AIAttachment(kind: .links, title: "merge request", fileName: "mr", content: .link("https://gitlab.com/example/app/-/merge_requests/1")), delivery: .link("https://gitlab.com/example/app/-/merge_requests/1"))
        let skipped = AIAttachmentPlan(attachment: AIAttachment(kind: .testPictures, title: "picture", fileName: "p.png", content: .file("/p.png")), delivery: .skipped("too big"))

        let list = AILaunchPromptPolicy.attachmentList([
            AIAttachmentWritten(plan: log, path: "/s/build.log", bytes: 52_000),
            AIAttachmentWritten(plan: link, path: nil, bytes: nil),
            AIAttachmentWritten(plan: skipped, path: nil, bytes: nil),
        ])

        #expect(list == "- `/s/build.log`: build log, the last 1 of 1,240 lines, secrets masked (50 KB)\n- merge request: https://gitlab.com/example/app/-/merge_requests/1")
    }
}
