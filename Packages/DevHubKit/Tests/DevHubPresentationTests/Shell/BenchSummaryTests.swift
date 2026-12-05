import Testing
@testable import DevHubPresentation

@Suite struct BenchSummaryTests {
    @Test func noStepsGiveNoSummary() {
        #expect(BenchSummary.summary(ofSeconds: []) == nil)
    }

    @Test func secondsBecomeMillisecondsWithPercentilesAndCounts() {
        let seconds = [0.004, 0.010, 0.020, 0.060]

        let summary = BenchSummary.summary(ofSeconds: seconds)

        #expect(summary == BenchSummary(steps: 4, meanMs: 23.5, p50Ms: 20, p95Ms: 60, maxMs: 60, over8ms: 3, over16ms: 2, over50ms: 1))
    }

    @Test func valuesAreRoundedToHundredths() {
        let summary = BenchSummary.summary(ofSeconds: [0.0012345])

        #expect(summary?.maxMs == 1.23)
        #expect(summary?.meanMs == 1.23)
    }
}
