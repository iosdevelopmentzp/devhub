import DevHubDomain
import Testing
@testable import DevHubPresentation

@Suite struct ClipboardKindFilterTests {
    @Test func eachFilterHasATitleAndMatchesItsKind() {
        #expect(ClipboardKindFilter.allCases.map(\.title) == ["All", "Text", "Images"])
        #expect(ClipboardKindFilter.all.matches(.image))
        #expect(ClipboardKindFilter.text.matches(.image) == false)
        #expect(ClipboardKindFilter.images.matches(.image))
    }
}
