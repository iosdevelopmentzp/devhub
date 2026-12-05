import DevHubDomain
import DevHubUI
import Testing
@testable import DevHubPresentation

@Suite struct NetworkToolbarMapperTests {
    @Test func filtersAreAllFailedAndSlow() {
        let model = map(isPaused: false, pending: 0, shown: 0, total: 0)

        #expect(model.filters.map(\.title) == ["All", "Failed", "Slow"])
        #expect(model.filters.map(\.id) == [.all, .failed, .slow])
    }

    @Test func countShowsTheFilteredPart() {
        #expect(map(isPaused: false, pending: 0, shown: 4, total: 4).countText == "4 requests")
        #expect(map(isPaused: false, pending: 0, shown: 1, total: 4).countText == "1 of 4 requests")
        #expect(map(isPaused: false, pending: 0, shown: 1, total: 1).countText == "1 request")
        #expect(map(isPaused: false, pending: 0, shown: 0, total: 1).countText == "0 of 1 request")
    }

    @Test func waitingRequestsShowOnlyWhilePaused() {
        let running = map(isPaused: false, pending: 3, shown: 0, total: 0)
        let pausedEmpty = map(isPaused: true, pending: 0, shown: 0, total: 0)
        let pausedWaiting = map(isPaused: true, pending: 3, shown: 0, total: 0)

        #expect(running.isPaused == false)
        #expect(running.pendingText == nil)
        #expect(running.pauseHint.hasPrefix("Pause"))
        #expect(pausedEmpty.isPaused)
        #expect(pausedEmpty.pendingText == nil)
        #expect(pausedEmpty.pauseHint == "Resume the list")
        #expect(pausedWaiting.pendingText == "3 new")
        #expect(pausedWaiting.pauseHint == "Resume and show 3 new requests")
    }

    @Test func clearNeedsSomethingToClear() {
        #expect(map(isPaused: false, pending: 0, shown: 0, total: 0).canClear == false)
        #expect(map(isPaused: true, pending: 1, shown: 0, total: 0).canClear)
        #expect(map(isPaused: false, pending: 0, shown: 0, total: 2).canClear)
    }

    private func map(isPaused: Bool, pending: Int, shown: Int, total: Int) -> NetworkToolbarModel {
        NetworkToolbarMapper.model(isPaused: isPaused, pendingCount: pending, shownCount: shown, totalCount: total)
    }
}
