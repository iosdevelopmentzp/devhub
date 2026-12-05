import DevHubDomain
import DevHubUI
import Testing
@testable import DevHubPresentation

@Suite struct UsageChipMapperTests {
    private func meter(_ id: String, _ title: String, _ fraction: Double, tint: Tint? = nil) -> UsageMeterModel {
        UsageMeterModel(id: id, title: title, percentText: "\(Int(fraction * 100))%", fraction: fraction, levelTint: tint, resetText: "Resets in 2h")
    }

    private func provider(_ id: String, meters: [UsageMeterModel]?, error: String? = nil) -> UsageProviderModel {
        UsageProviderModel(
            id: id,
            title: id == "claude" ? "Claude" : "Copilot",
            summary: meters.map { UsageSummaryModel(meters: $0, planTag: TagModel("Max", tint: .indigo), updatedText: "Updated now", note: nil) },
            error: error,
            loadingText: "Loading usage…",
            unavailableText: "Usage unavailable",
            usageURL: nil
        )
    }

    private var claude: UsageProviderModel {
        provider("claude", meters: [meter("five_hour", "Session", 0.35), meter("seven_day", "Week", 0.18), meter("opus", "Week · Fable", 0.32)])
    }

    private var copilot: UsageProviderModel {
        provider("copilot", meters: [meter("premium", "Premium", 0.42)])
    }

    @Test func theTextListsEveryLimitInOrder() throws {
        let model = try #require(UsageChipMapper.model(for: [claude, copilot], isRefreshing: false, isShown: true))

        #expect(model.text == "35% · 18% · 32% · 42%")
        #expect(model.showsWarning == false)
    }

    @Test func theBarShowsTheFullestLimitWithItsLevel() throws {
        let busy = provider("claude", meters: [meter("five_hour", "Session", 0.9, tint: .red), meter("seven_day", "Week", 0.6, tint: .orange)])

        let model = try #require(UsageChipMapper.model(for: [busy, copilot], isRefreshing: false, isShown: true))

        #expect(model.fraction == 0.9)
        #expect(model.barTint == .red)
        #expect(model.hint.contains("The bar shows the fullest limit, Session."))
    }

    @Test func theFirstOfTwoEqualLimitsWins() throws {
        let even = provider("claude", meters: [meter("five_hour", "Session", 0.5), meter("seven_day", "Week", 0.5)])

        let model = try #require(UsageChipMapper.model(for: [even], isRefreshing: false, isShown: true))

        #expect(model.hint.contains("fullest limit, Session."))
    }

    @Test func theHintNamesEveryProviderAndTheDetails() throws {
        let model = try #require(UsageChipMapper.model(for: [claude, copilot], isRefreshing: false, isShown: true))

        #expect(model.hint == "Claude: Session 35%, Week 18%, Week · Fable 32%. Copilot: Premium 42%. The bar shows the fullest limit, Premium. Click for the details of today.")
    }

    @Test func theSettingHidesTheChip() {
        #expect(UsageChipMapper.model(for: [claude], isRefreshing: false, isShown: false) == nil)
        #expect(UsageChipMapper.model(for: [], isRefreshing: false, isShown: true) == nil)
    }

    @Test func aProviderThatFailedNextToOneThatAnsweredShowsAWarning() throws {
        let failed = provider("copilot", meters: nil, error: "gh is not logged in")

        let model = try #require(UsageChipMapper.model(for: [claude, failed], isRefreshing: false, isShown: true))

        #expect(model.text == "35% · 18% · 32%")
        #expect(model.showsWarning)
        #expect(model.hint.contains("Copilot: gh is not logged in."))
    }

    @Test func nothingReadYetSaysItIsReading() throws {
        let model = try #require(UsageChipMapper.model(for: [provider("claude", meters: nil)], isRefreshing: true, isShown: true))

        #expect(model.text == "Usage…")
        #expect(model.fraction == nil)
        #expect(model.showsWarning == false)
    }

    @Test func everyProviderFailedShowsTheReason() throws {
        let failed = provider("claude", meters: nil, error: "No Claude login")

        let model = try #require(UsageChipMapper.model(for: [failed], isRefreshing: false, isShown: true))

        #expect(model.text == "Usage")
        #expect(model.showsWarning)
        #expect(model.hint == "Cannot read the usage: No Claude login Click for the details of today.")
    }

    @Test func thePreviewBuilds() {
        #expect(UsageChipModel.preview.text.contains(" · "))
        #expect(UsageChipModel.preview.fraction == 0.42)
    }
}
