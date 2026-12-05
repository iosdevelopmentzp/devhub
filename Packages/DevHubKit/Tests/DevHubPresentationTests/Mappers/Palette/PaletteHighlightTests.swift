import Testing
@testable import DevHubPresentation

@Suite struct PaletteHighlightTests {
    private func parts(_ words: [String], in title: String) -> [String] {
        PaletteHighlight.ranges(of: words, in: title).map { String(title[$0]) }
    }

    @Test func aWordIsFoundInAnyCase() {
        #expect(parts(["build"], in: "Run Last Build") == ["Build"])
    }

    @Test func everyWordGetsItsFirstMatchInTitleOrder() {
        #expect(parts(["run", "build"], in: "Build & Run on iPhone") == ["Build", "Run"])
    }

    @Test func overlappingMatchesJoin() {
        #expect(parts(["bui", "uild"], in: "Build") == ["Build"])
    }

    @Test func aWordOnlyInTheSubtitleMarksNothing() {
        #expect(parts(["tab"], in: "Git").isEmpty)
        #expect(parts([], in: "Git").isEmpty)
    }

    @Test func theQuerySplitsAtSpaces() {
        #expect(PaletteHighlight.words(in: "  build   run ") == ["build", "run"])
        #expect(PaletteHighlight.words(in: " ").isEmpty)
    }
}
