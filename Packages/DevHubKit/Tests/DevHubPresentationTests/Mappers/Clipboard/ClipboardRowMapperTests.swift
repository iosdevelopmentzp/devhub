import DevHubDomain
import Foundation
import Testing
@testable import DevHubPresentation

@Suite struct ClipboardRowMapperTests {
    @Test func aTextRowShowsItsTextSourceAndSize() {
        let model = ClipboardRowMapper.model(for: ClipboardSample.branch)

        #expect(model.kind == .text)
        #expect(model.name == nil)
        #expect(model.preview == "feature/ABC-123-short-title")
        #expect(model.imageText == nil)
        #expect(model.sizeText.isEmpty == false)
        #expect(model.source == "Xcode")
        #expect(model.copiedAt == ClipboardSample.start)
        #expect(model.isPinned == false)
        #expect(model.pinTitle == "Pin…")
        #expect(model.pinIcon == "pin")
        #expect(model.confirmsDelete == false)
    }

    @Test func anImageRowShowsItsPixelSize() {
        let model = ClipboardRowMapper.model(for: ClipboardSample.screenshot)

        #expect(model.kind == .image)
        #expect(model.preview.isEmpty)
        #expect(model.imageText?.hasPrefix("1280 × 720 · ") == true)
        #expect(model.source == "Preview")
    }

    @Test func aPinnedRowShowsItsNameAndConfirmsDelete() {
        let model = ClipboardRowMapper.model(for: ClipboardSample.snippet)

        #expect(model.name == "Status check")
        #expect(model.isPinned)
        #expect(model.pinTitle == "Unpin")
        #expect(model.pinIcon == "pin.slash")
        #expect(model.confirmsDelete)
        #expect(model.source == nil)
    }

    @Test func aPinWithoutANameHasNoTitle() {
        var item = ClipboardSample.branch
        item.pinName = ""

        let model = ClipboardRowMapper.model(for: item)

        #expect(model.name == nil)
        #expect(model.isPinned)
    }

    @Test(arguments: [
        ("one", "one"),
        ("\n\n  first  \n\nsecond\nthird", "first\nsecond"),
        (String(repeating: "x", count: 250), String(repeating: "x", count: 200) + "…"),
    ])
    func thePreviewHasTwoShortLines(text: String, expected: String) {
        #expect(ClipboardRowMapper.preview(of: text) == expected)
    }

    @Test func thePreviewModelsStayValid() {
        #expect(ClipboardRowModel.preview.kind == .text)
        #expect(ClipboardRowModel.imagePreview.imageText != nil)
        #expect(ClipboardRowModel.imagePreview.isPinned)
    }
}
