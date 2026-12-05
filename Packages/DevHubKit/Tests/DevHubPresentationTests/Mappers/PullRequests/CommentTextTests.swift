import Testing
@testable import DevHubPresentation

@Suite struct CommentTextTests {
    @Test(arguments: [
        ("One", ["One"]),
        ("One\ntwo", ["One\ntwo"]),
        ("One\n\nTwo", ["One", "Two"]),
        ("\n\nOne\n \n\t\nTwo\n\n", ["One", "Two"]),
        ("", []),
        ("  \n ", []),
    ])
    func paragraphsSplitAtEmptyLines(text: String, paragraphs: [String]) {
        #expect(CommentText.paragraphs(text) == paragraphs)
    }

    @Test func theFirstLineIsTrimmed() {
        #expect(CommentText.firstLine("  Move it.  \nThen test.") == "Move it.")
        #expect(CommentText.firstLine("") == "")
    }
}
