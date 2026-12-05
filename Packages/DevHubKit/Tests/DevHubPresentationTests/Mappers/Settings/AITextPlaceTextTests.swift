import Foundation
import Testing
import DevHubDomain
@testable import DevHubPresentation

@Suite struct AITextPlaceTextTests {
    @Test(arguments: [
        (AITextPlace.commitMessage, "Full context for Write with AI in the commit box"),
        (AITextPlace.newRequest, "Full context for Write with AI in a new request"),
        (AITextPlace.explain, "Full context for Explain"),
    ])
    func everyPlaceHasItsRowTitle(place: AITextPlace, title: String) {
        #expect(AITextPlaceText.fullContextTitle(for: place) == title)
    }

    @Test func theFooterSaysWhatOffLeavesOut() {
        #expect(AITextPlaceText.footer.contains("global skills, hooks, plugins and MCP servers"))
        #expect(AITextPlaceText.footer.contains("The setup of the project still loads"))
    }
}
