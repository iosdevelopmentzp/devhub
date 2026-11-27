import DevHubDomain
import Foundation
import Testing
@testable import DevHubData

@Suite struct CircleCIFlakyTestParserTests {
    @Test func theInsightsAnswerBecomesFlakyTests() throws {
        let tests = try CircleCIFlakyTestParser.tests(from: CircleCIFixture.flakyTests)

        #expect(tests == [
            CIFlakyTest(className: "LoginViewModelTests", name: "testRetryAfterTimeout", jobName: "unit-tests", workflowName: "build-and-test", timesFlaked: 7),
        ])
    }

    @Test func readsTheLiveSnakeCaseContractEvenWhenTheListIsPartial() throws {
        let data = Data(#"{"flaky_tests":[{"classname":"LoginTests","test_name":"testRetry","job_name":"unit-tests","workflow_name":"build","times_flaked":3}],"total_flaky_tests":2}"#.utf8)
        #expect(try CircleCIFlakyTestParser.tests(from: data) == [
            CIFlakyTest(className: "LoginTests", name: "testRetry", jobName: "unit-tests", workflowName: "build", timesFlaked: 3),
        ])
    }

    @Test func distinguishesAnEmptyListFromAMissingList() throws {
        #expect(try CircleCIFlakyTestParser.tests(from: Data(#"{"flaky_tests":[],"total_flaky_tests":0}"#.utf8)).isEmpty)
        #expect(throws: CIError.self) {
            try CircleCIFlakyTestParser.tests(from: Data(#"{"total_flaky_tests":0}"#.utf8))
        }
    }

    @Test func brokenJSONIsACommandError() {
        #expect(throws: CIError.self) {
            try CircleCIFlakyTestParser.tests(from: Data("[".utf8))
        }
    }
}
