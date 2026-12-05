import Foundation
import Testing
@testable import DevHubDomain

@Suite struct AILaunchFactsPolicyTests {
    @Test func buildFactsListErrorsAndWarningsWithTheirPlace() {
        let facts = AILaunchFactsPolicy.render(.build(scheme: "ExampleApp", checkoutName: "~/repo", issues: AILaunchFixture.issues), omitting: [])

        #expect(facts.text.hasPrefix("# Build errors of ExampleApp in ~/repo\n\nThe build of ExampleApp failed with 1 error."))
        #expect(facts.text.contains("## Compiler errors\n\n- `App/Login.swift:12`: Cannot find 'user' in scope"))
        #expect(facts.text.contains("## Warnings (fix only when they touch the errors above)\n\n- `App/Feed.swift:40`: Unused value"))
        #expect(facts.blocks["errors"]?.contains("App/Login.swift:12") == true)
    }

    @Test func theErrorListStopsAtTwoHundredLines() {
        let issues = (1...205).map { BuildIssue(severity: .error, path: "A.swift", line: $0, column: nil, message: "e") }

        let facts = AILaunchFactsPolicy.render(.build(scheme: "S", checkoutName: "c", issues: issues), omitting: [])

        #expect(facts.text.contains("- `A.swift:200`: e\n- and 5 more"))
        #expect(facts.text.contains("A.swift:201") == false)
    }

    @Test func anOmittedErrorListLeavesOnlyTheTitle() {
        let facts = AILaunchFactsPolicy.render(.build(scheme: "S", checkoutName: "c", issues: AILaunchFixture.issues), omitting: [.issues])

        #expect(facts.text.contains("Compiler errors") == false)
    }

    @Test func testFactsListEachFailure() {
        let failure = TestFailure(test: "LoginTests.testWrongPassword", file: "LoginTests.swift", path: nil, line: 42, message: "not equal")
        let facts = AILaunchFactsPolicy.render(.tests(AILaunchTestFacts(scheme: "App", checkoutName: "wt", passed: 3, failed: 1, skipped: 0, failures: [failure], issues: [])), omitting: [])

        #expect(facts.text.contains("The run gave 3 passed, 1 failed and 0 skipped tests."))
        #expect(facts.text.contains("### Failure 1: `LoginTests.testWrongPassword` (`LoginTests.swift:42`)\n\n> not equal"))
        #expect(facts.blocks["failures"]?.isEmpty == false)
    }

    @Test func reviewFactsUseTheReferenceOfTheHost() {
        let thread = ReviewThread(id: "1", noteID: nil, author: "sam", body: "Move it", createdAt: nil, filePath: "a.swift", line: 3, isOnOldLine: true, replies: [])
        let facts = AILaunchFactsPolicy.render(.reviewThreads(AILaunchReviewFacts(reference: "#12", title: "Login", sourceBranch: "feature/x", targetBranch: "main", url: "https://github.com/example/app/pull/12", threads: [thread])), omitting: [])

        #expect(facts.text.hasPrefix("# Review threads of #12: Login"))
        #expect(facts.text.contains("## Thread 1: `a.swift:3` (a removed line)"))
        #expect(facts.blocks["threads"]?.hasPrefix("## Thread 1") == true)
    }

    @Test func theSummaryCountsWhatThePromptHolds() {
        #expect(AILaunchFactsPolicy.summary(.build(scheme: "S", checkoutName: "c", issues: AILaunchFixture.issues)) == "1 error, 1 warning")
        #expect(AILaunchFactsPolicy.summary(.none) == "")
    }
}
