import Foundation
import Testing
@testable import DevHubDomain

@Suite struct AIAttachmentPolicyTests {
    private func attachment(_ kind: AIAttachmentKind, _ content: AIAttachmentContent, name: String = "file") -> AIAttachment {
        AIAttachment(kind: kind, title: kind.title, fileName: name, content: content)
    }

    @Test func shortTextGoesIntoThePromptAndLongTextBecomesAFile() {
        let short = String(repeating: "a", count: AIAttachmentPolicy.promptCharacterLimit)
        let long = Array(repeating: "line", count: 3_000).joined(separator: "\n")

        let plans = AIAttachmentPolicy.plan([attachment(.ticketText, .text(short)), attachment(.ticketText, .text(long), name: "ticket.txt")])

        #expect(plans[0].delivery == .inPrompt(short))
        #expect(plans[1].delivery == .textFile(lines: Array(repeating: "line", count: 3_000), total: 3_000))
    }

    @Test(arguments: [
        (AIAttachmentKind.buildLog, 20_000),
        (.appLog, 2_000),
        (.jobLog, 5_000),
        (.output, 5_000),
    ])
    func aLogKeepsItsLastLinesUpToTheLimit(kind: AIAttachmentKind, limit: Int) {
        let lines = (1...(limit + 10)).map(String.init)

        let plan = AIAttachmentPolicy.plan([attachment(kind, .lines(lines))])[0]

        #expect(plan.delivery == .textFile(lines: Array(lines.suffix(limit)), total: limit + 10))
    }

    @Test func aShortOutputGoesIntoThePrompt() {
        let lines = (1...AIAttachmentPolicy.outputPromptLineLimit).map(String.init)

        #expect(AIAttachmentPolicy.plan([attachment(.output, .lines(lines))])[0].delivery == .inPrompt(lines.joined(separator: "\n")))
    }

    @Test func picturesAreCopiedUpToTenWithAFiveMegabyteLimit() {
        let pictures = (1...11).map { attachment(.testPictures, .file("/x/\($0).png"), name: "attachments/\($0).png") }

        let plans = AIAttachmentPolicy.plan(pictures)

        #expect(plans[0].delivery == .copy(path: "/x/1.png", byteLimit: 5 * 1024 * 1024))
        #expect(plans[9].delivery == .copy(path: "/x/10.png", byteLimit: 5 * 1024 * 1024))
        #expect(plans[10].delivery == .skipped("More than 10 pictures"))
    }

    @Test func theCrashReportIsCopiedAndTheResultBundleIsALink() {
        let plans = AIAttachmentPolicy.plan([
            attachment(.crashReport, .file("/r/a.ips"), name: "crash.ips"),
            attachment(.resultBundle, .file("/r/run.xcresult")),
        ])

        #expect(plans[0].delivery == .copy(path: "/r/a.ips", byteLimit: 2 * 1024 * 1024))
        #expect(plans[1].delivery == .link("/r/run.xcresult"))
    }

    @Test func anOversizedCrashReportBecomesALinkAndAnOversizedPictureIsLeftOut() {
        #expect(AIAttachmentPolicy.oversized(attachment(.crashReport, .file("/r/a.ips")), path: "/r/a.ips") == .link("/r/a.ips"))
        #expect(AIAttachmentPolicy.oversized(attachment(.testPictures, .file("/x.png")), path: "/x.png") == .skipped("Larger than the limit"))
    }

    @Test func linksStopAtTwenty() {
        let links = (1...21).map { attachment(.links, .link("https://example.com/\($0)"), name: "\($0)") }

        let plans = AIAttachmentPolicy.plan(links)

        #expect(plans[19].delivery == .link("https://example.com/20"))
        #expect(plans[20].delivery == .skipped("More than 20 links"))
    }

    @Test func limitedLinesNameTheRest() {
        #expect(AIAttachmentPolicy.limitedLines(["a", "b", "c"], limit: 2) == ["a", "b", "- and 1 more"])
        #expect(AIAttachmentPolicy.limitedLines(["a"], limit: 2) == ["a"])
    }
}
