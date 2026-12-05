import SwiftUI
import Testing
@testable import DevHubPresentation

@Suite struct PullRequestDetailsFindShortcutTests {
    @Test func thePageFindsWithCommandF() {
        let shortcut = PullRequestDetailsFindShortcut.shortcut(isPage: true)

        #expect(shortcut == .page)
        #expect(shortcut.modifiers == .command)
        #expect(shortcut.symbol == "⌘F")
    }

    @Test func theSplitPaneLeavesCommandFToTheListFilter() {
        let shortcut = PullRequestDetailsFindShortcut.shortcut(isPage: false)

        #expect(shortcut == .splitPane)
        #expect(shortcut.modifiers == [.command, .option])
        #expect(shortcut.symbol == "⌥⌘F")
    }
}
