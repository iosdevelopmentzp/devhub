import DevHubTestSupport
import Foundation
import Testing
@testable import DevHubData

@Suite struct AIActivityTailReaderTests {
    private let directory: TemporaryDirectory
    private let file: URL

    init() throws {
        directory = try TemporaryDirectory()
        file = directory.url.appendingPathComponent("log.jsonl")
    }

    @Test func theFirstReadGivesTheFullLinesAndKeepsTheCutOne() throws {
        try write("one\ntwo\nthr")
        var reader = AIActivityTailReader()

        let chunk = reader.read(file)

        #expect(chunk == AIActivityTailReader.Chunk(lines: [line("one"), line("two")], restarted: true))
        #expect(reader.offset == 8)
    }

    @Test func anAppendGivesOnlyTheNewLines() throws {
        try write("one\n")
        var reader = AIActivityTailReader()
        _ = reader.read(file)

        try append("two\nthree\n")

        #expect(reader.read(file) == AIActivityTailReader.Chunk(lines: [line("two"), line("three")], restarted: false))
    }

    @Test func aCutLineComesWhenItsEndArrives() throws {
        try write("one\ntw")
        var reader = AIActivityTailReader()
        _ = reader.read(file)

        try append("o\n")

        #expect(reader.read(file) == AIActivityTailReader.Chunk(lines: [line("two")], restarted: false))
    }

    @Test func anUnchangedFileGivesNothing() throws {
        try write("one\n")
        var reader = AIActivityTailReader()
        _ = reader.read(file)

        #expect(reader.read(file) == nil)
    }

    @Test func aShorterFileIsReadFromTheStart() throws {
        try write("one\ntwo\nthree\n")
        var reader = AIActivityTailReader()
        _ = reader.read(file)

        let handle = try FileHandle(forWritingTo: file)
        try handle.truncate(atOffset: 0)
        try handle.write(contentsOf: Data("new\n".utf8))
        try handle.close()

        #expect(reader.read(file) == AIActivityTailReader.Chunk(lines: [line("new")], restarted: true))
    }

    @Test func aReplacedFileIsReadFromTheStart() throws {
        try write("one\ntwo\n")
        var reader = AIActivityTailReader()
        _ = reader.read(file)

        try FileManager.default.removeItem(at: file)
        try write("one\ntwo\nthree\n")

        #expect(reader.read(file) == AIActivityTailReader.Chunk(lines: [line("one"), line("two"), line("three")], restarted: true))
    }

    @Test func aDeletedFileGivesNothingAndStartsAgainLater() throws {
        try write("one\n")
        var reader = AIActivityTailReader()
        _ = reader.read(file)

        try FileManager.default.removeItem(at: file)
        let missing = reader.read(file)
        try write("two\n")

        #expect(missing == nil)
        #expect(reader.read(file) == AIActivityTailReader.Chunk(lines: [line("two")], restarted: true))
    }

    @Test func aBigFileIsReadFromItsLastWindowWithoutTheCutFirstLine() throws {
        let filler = String(repeating: "a", count: 1023)
        let lines = (0..<600).map { "\($0) \(filler)" }
        try write(lines.joined(separator: "\n") + "\n")
        var reader = AIActivityTailReader()
        let read = reader.read(file)

        let chunk = try #require(read)

        #expect(chunk.restarted)
        #expect(chunk.lines.last == line(lines[599]))
        #expect(chunk.lines.count < 513)
        #expect(chunk.lines.allSatisfy { $0.count >= 1025 })
    }

    @Test func anAppendBiggerThanTheWindowStartsAgain() throws {
        try write("one\n")
        var reader = AIActivityTailReader()
        _ = reader.read(file)

        try append(String(repeating: "b", count: 600 * 1024) + "\nlast\n")

        #expect(reader.read(file) == AIActivityTailReader.Chunk(lines: [line("last")], restarted: true))
    }

    private func write(_ text: String) throws {
        try Data(text.utf8).write(to: file)
    }

    private func append(_ text: String) throws {
        let handle = try FileHandle(forWritingTo: file)
        try handle.seekToEnd()
        try handle.write(contentsOf: Data(text.utf8))
        try handle.close()
    }

    private func line(_ text: String) -> Data {
        Data(text.utf8)
    }
}
