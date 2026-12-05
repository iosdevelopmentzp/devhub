import Testing
@testable import DevHubPresentation

@Suite struct FeatureRegistryTests {
    @Test func everyFeatureIDResolvesToItsFeature() {
        for id in FeatureID.allCases {
            #expect(FeatureRegistry.feature(id).id == id)
        }
        #expect(FeatureRegistry.all.map(\.id) == FeatureID.allCases)
    }

    @Test func defaultFeatureIsHome() {
        #expect(FeatureRegistry.defaultFeatureID == .home)
    }

    @Test func settingsIsHiddenFromTheTabBarAndHasNoSearch() {
        let settings = FeatureRegistry.feature(.settings)

        #expect(settings.showsInTabBar == false)
        #expect(settings.searchPrompt == nil)
        #expect(FeatureRegistry.tabBarFeatures.map(\.id) == FeatureID.allCases.filter { $0 != .settings && $0 != .notifications })
    }

    @Test func everyTabHasTitleIconAndSearchPrompt() {
        for feature in FeatureRegistry.tabBarFeatures {
            #expect(feature.title.isEmpty == false)
            #expect(feature.systemImage.isEmpty == false)
            #expect(feature.searchPrompt?.isEmpty == false || feature.id == .utils)
        }
    }

    @Test func everyPromptStartsWithFilter() {
        for feature in FeatureRegistry.all {
            guard let prompt = feature.searchPrompt else { continue }
            #expect(prompt.hasPrefix("Filter "), "\(feature.id): \(prompt)")
        }
        #expect(FeatureRegistry.feature(.pullRequests).searchPrompt(.gitLab) == "Filter merge requests")
    }

    @Test func gitPullRequestsAndWorktreesHaveIconsOfDifferentShapes() {
        let icons = [FeatureID.git, .pullRequests, .worktrees].map { FeatureRegistry.feature($0).systemImage }

        #expect(icons == ["arrow.triangle.branch", "text.bubble", "square.stack.3d.up"])
    }

    @Test func utilsTakesItsSearchPromptFromTheSubTab() {
        #expect(FeatureRegistry.feature(.utils).searchPrompt == nil)
    }
}
