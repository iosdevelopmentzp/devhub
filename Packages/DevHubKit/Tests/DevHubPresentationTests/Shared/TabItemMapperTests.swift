import DevHubDomain
import DevHubUI
import Testing
@testable import DevHubPresentation

@Suite struct TabItemMapperTests {
    private let qa = TabConfig(id: "qa", title: "QA", icon: "wrench", searchPrompt: "Search QA tools", placement: .bar)
    private let ops = TabConfig(id: "ops", title: "Ops")

    @Test func theBarHoldsTheBuiltInTabsThenTheCustomTabsPlacedThere() {
        let items = TabItemMapper.items(in: .bar, layout: TabLayout(), customTabs: [qa, ops], words: .gitHub)

        #expect(items.count == FeatureRegistry.tabBarFeatures.count + 1)
        #expect(items.first?.id == .feature(.home))
        #expect(items.last == TabItem(id: .custom("qa"), title: "QA", systemImage: "wrench", searchPrompt: "Search QA tools"))
    }

    @Test func utilsHoldsTheUtilitiesThenTheOtherCustomTabs() {
        let items = TabItemMapper.items(in: .utils, layout: TabLayout(), customTabs: [qa, ops], words: .gitHub)

        #expect(items.map(\.id) == [.utility(.compressVideo), .utility(.tickets), .utility(.disk), .utility(.ports), .utility(.environment), .utility(.clipboard), .utility(.dependencies), .custom("ops")])
        #expect(items.first == TabItem(id: .utility(.compressVideo), title: "Compress Video", systemImage: "film", searchPrompt: "Filter videos"))
        #expect(items.last == TabItem(id: .custom("ops"), title: "Ops", systemImage: TabItemMapper.customIcon, searchPrompt: "Filter Ops"))
    }

    @Test func theLayoutMovesTabsBetweenTheBarAndUtils() {
        let layout = TabLayout().moving(.feature(.logs), to: .utils, customTabs: []).moving(.utility(.compressVideo), to: .bar, customTabs: [])

        let bar = TabItemMapper.items(in: .bar, layout: layout, customTabs: [], words: .gitHub).map(\.id)
        let utils = TabItemMapper.items(in: .utils, layout: layout, customTabs: [], words: .gitHub).map(\.id)

        #expect(bar.contains(.feature(.logs)) == false)
        #expect(bar.last == .utility(.compressVideo))
        #expect(utils == [.feature(.logs), .utility(.tickets), .utility(.disk), .utility(.ports), .utility(.environment), .utility(.clipboard), .utility(.dependencies)])
    }

    @Test func allItemsListTheBarThenUtils() {
        let all = TabItemMapper.allItems(layout: TabLayout(), customTabs: [ops], words: .gitHub).map(\.id)

        #expect(all.suffix(8) == [.utility(.compressVideo), .utility(.tickets), .utility(.disk), .utility(.ports), .utility(.environment), .utility(.clipboard), .utility(.dependencies), .custom("ops")])
        #expect(all.count == FeatureRegistry.tabBarFeatures.count + 8)
    }

    @Test func aCustomTabWithoutAPromptFiltersByItsTitle() {
        #expect(TabItemMapper.item(for: ops).searchPrompt == "Filter Ops")
    }

    // MARK: Marks

    @Test func pullRequestsCountTheReviewsThatWait() {
        let sources = TabMarkSources(reviewCount: 3, isBuildRunning: false, isLogStreamRunning: false)

        let mark = TabItemMapper.mark(for: .feature(.pullRequests), sources: sources, words: .gitLab)

        #expect(mark == TabMark(kind: .count(3), tint: .blue, hint: "3 merge requests wait for your review"))
    }

    @Test func oneReviewWaitsInTheSingular() {
        let sources = TabMarkSources(reviewCount: 1, isBuildRunning: false, isLogStreamRunning: false)

        #expect(TabItemMapper.mark(for: .feature(.pullRequests), sources: sources, words: .gitHub)?.hint == "1 pull request waits for your review")
    }

    @Test func aRunningBuildPulsesOnSimulators() {
        let sources = TabMarkSources(reviewCount: 0, isBuildRunning: true, isLogStreamRunning: false)

        #expect(TabItemMapper.mark(for: .feature(.simulators), sources: sources, words: .gitHub) == TabMark(kind: .pulse, tint: .blue, hint: "A build runs"))
        #expect(TabItemMapper.mark(for: .feature(.logs), sources: sources, words: .gitHub) == nil)
    }

    @Test func aRunningStreamPutsADotOnLogs() {
        let sources = TabMarkSources(reviewCount: 0, isBuildRunning: false, isLogStreamRunning: true)

        #expect(TabItemMapper.mark(for: .feature(.logs), sources: sources, words: .gitHub) == TabMark(kind: .dot, tint: .green, hint: "A log stream runs"))
        #expect(TabItemMapper.mark(for: .feature(.simulators), sources: sources, words: .gitHub) == nil)
    }

    @Test func changesInTheActiveCheckoutPutADotOnGit() {
        let sources = TabMarkSources(reviewCount: 0, isBuildRunning: false, isLogStreamRunning: false, contextChangedFiles: 3)

        #expect(TabItemMapper.mark(for: .feature(.git), sources: sources, words: .gitHub) == TabMark(kind: .dot, tint: .blue, hint: "3 changed files in the active checkout"))
        #expect(TabItemMapper.mark(for: .feature(.home), sources: sources, words: .gitHub) == nil)
    }

    @Test func aCleanOrUnreadCheckoutHasNoGitDot() {
        let clean = TabMarkSources(reviewCount: 0, isBuildRunning: false, isLogStreamRunning: false)

        #expect(TabItemMapper.mark(for: .feature(.git), sources: clean, words: .gitHub) == nil)
    }

    @Test func aWaitingAISessionPutsAnOrangeDotOnAI() {
        let sources = TabMarkSources(reviewCount: 0, isBuildRunning: false, isLogStreamRunning: false, aiWorkingCount: 2, aiWaitingCount: 1)

        #expect(TabItemMapper.mark(for: .feature(.ai), sources: sources, words: .gitHub) == TabMark(kind: .dot, tint: .orange, hint: "1 AI session waits for you"))
        #expect(TabItemMapper.mark(for: .feature(.home), sources: sources, words: .gitHub) == nil)
    }

    @Test func aWorkingAISessionPulsesOnAI() {
        let one = TabMarkSources(reviewCount: 0, isBuildRunning: false, isLogStreamRunning: false, aiWorkingCount: 1)
        let two = TabMarkSources(reviewCount: 0, isBuildRunning: false, isLogStreamRunning: false, aiWorkingCount: 2, aiWaitingCount: 0)
        let waiting = TabMarkSources(reviewCount: 0, isBuildRunning: false, isLogStreamRunning: false, aiWaitingCount: 3)

        #expect(TabItemMapper.mark(for: .feature(.ai), sources: one, words: .gitHub) == TabMark(kind: .pulse, tint: .blue, hint: "1 AI session works"))
        #expect(TabItemMapper.mark(for: .feature(.ai), sources: two, words: .gitHub)?.hint == "2 AI sessions work")
        #expect(TabItemMapper.mark(for: .feature(.ai), sources: waiting, words: .gitHub)?.hint == "3 AI sessions wait for you")
    }

    @Test func nothingRunsNoMark() {
        let idle = TabMarkSources(reviewCount: 0, isBuildRunning: false, isLogStreamRunning: false)
        let busy = TabMarkSources(reviewCount: 2, isBuildRunning: true, isLogStreamRunning: true)

        for id in [TabID.feature(.pullRequests), .feature(.simulators), .feature(.logs), .feature(.ai)] {
            #expect(TabItemMapper.mark(for: id, sources: idle, words: .gitHub) == nil)
        }
        #expect(TabItemMapper.mark(for: .feature(.home), sources: busy, words: .gitHub) == nil)
        #expect(TabItemMapper.mark(for: .custom("qa"), sources: busy, words: .gitHub) == nil)
    }

    // MARK: Hints

    @Test func theHintNamesTheShortcutTheMarkAndTheDragRule() {
        let mark = TabMark(kind: .pulse, tint: .blue, hint: "A build runs")

        let hint = TabItemMapper.hint(title: "Simulators", shortcutIndex: 5, mark: mark, detail: FeatureTabBar.moveHint)

        #expect(hint == "Simulators (⌘5). A build runs. Drag to change the order. Right-click to move it to Utils.")
    }

    @Test func aTabAfterTheNinthHasNoShortcutInItsHint() {
        #expect(TabItemMapper.hint(title: "QA", shortcutIndex: 10, mark: nil, detail: FeatureTabBar.orderHint) == "QA. Drag to change the order.")
    }

    @Test func aMissingCustomTabFallsBackToHome() {
        #expect(TabItemMapper.item(for: .custom("gone"), customTabs: [qa], words: .gitHub).id == .feature(.home))
        #expect(TabItemMapper.item(for: .custom("qa"), customTabs: [qa], words: .gitHub).searchPrompt == "Search QA tools")
        #expect(TabItemMapper.item(for: .feature(.pullRequests), customTabs: [], words: .gitHub).title == "Pull Requests")
        #expect(TabItemMapper.item(for: .utility(.compressVideo), customTabs: [], words: .gitHub).title == "Compress Video")
    }
}
