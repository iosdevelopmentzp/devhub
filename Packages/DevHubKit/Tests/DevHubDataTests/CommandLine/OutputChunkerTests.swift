import DevHubTestSupport
import Foundation
import Testing
@testable import DevHubData

@Suite struct OutputChunkerTests {
    @Test func flushEmitsThePendingLinesAsOneChunk() {
        let chunks = CallbackRecorder<[String]>()
        let chunker = OutputChunker(interval: .seconds(60)) { chunks.append($0) }

        chunker.add("one")
        chunker.add("two")
        chunker.flush()

        #expect(chunks.values == [["one", "two"]])
    }

    @Test func flushWithNothingPendingEmitsNothing() {
        let chunks = CallbackRecorder<[String]>()
        let chunker = OutputChunker(interval: .seconds(60)) { chunks.append($0) }

        chunker.flush()

        #expect(chunks.values.isEmpty)
    }

    @Test func secondFlushEmitsOnlyNewLines() {
        let chunks = CallbackRecorder<[String]>()
        let chunker = OutputChunker(interval: .seconds(60)) { chunks.append($0) }

        chunker.add("one")
        chunker.flush()
        chunker.add("two")
        chunker.flush()

        #expect(chunks.values == [["one"], ["two"]])
    }

    @Test func emitsAfterTheIntervalWithoutAFlush() async throws {
        let chunks = CallbackRecorder<[String]>()
        let chunker = OutputChunker(interval: .milliseconds(20)) { chunks.append($0) }

        chunker.add("one")

        try await waitUntil { chunks.values == [["one"]] }
    }
}
