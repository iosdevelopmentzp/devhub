import DevHubDomain
import Testing
@testable import DevHubPresentation

@Suite struct SettingsSectionIDTests {
    @Test func theAnchorsFollowTheOrderOfTheSections() {
        #expect(SettingsSectionID.allCases.map { $0.anchorTitle(.gitHub) } == [
            "General", "Notifications", "AI Usage", "Pull Requests", "Projects", "Config", "Tools", "Tickets", "Git", "Doctor", "Disk", "About",
        ])
    }

    @Test func theRequestAnchorUsesTheWordOfTheHost() {
        #expect(SettingsSectionID.requests.anchorTitle(.gitLab) == "Merge Requests")
    }

    @Test func everyAnchorHasItsOwnIconAndID() {
        #expect(Set(SettingsSectionID.allCases.map(\.systemImage)).count == SettingsSectionID.allCases.count)
        #expect(Set(SettingsSectionID.allCases.map(\.id)).count == SettingsSectionID.allCases.count)
    }
}
