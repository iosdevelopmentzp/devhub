import Testing
@testable import DevHubPresentation

@Suite struct PaletteRecentsTests {
    @Test func theNewestPickComesFirst() {
        let recents = PaletteRecents().adding("tab:git").adding("action:build")

        #expect(recents.ids == ["action:build", "tab:git"])
    }

    @Test func aPickAgainMovesToTheTopWithoutADuplicate() {
        let recents = PaletteRecents().adding("tab:git").adding("action:build").adding("tab:git")

        #expect(recents.ids == ["tab:git", "action:build"])
    }

    @Test func onlyTheLastPicksAreKept() {
        let recents = (1...8).reduce(PaletteRecents()) { $0.adding("item:\($1)") }

        #expect(recents.ids == ["item:8", "item:7", "item:6", "item:5", "item:4"])
        #expect(recents.ids.count == PaletteRecents.limit)
    }
}
