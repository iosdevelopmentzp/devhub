import Foundation
import DevHubDomain
import DevHubUI

enum NetworkToolbarMapper {

    static func model(isPaused: Bool, pendingCount: Int, shownCount: Int, totalCount: Int) -> NetworkToolbarModel {
        let waiting = isPaused ? pendingCount : 0
        return NetworkToolbarModel(
            filters: NetworkRequestFilter.allCases.map { NetworkToolbarModel.FilterOption(id: $0, title: title(for: $0)) },
            isPaused: isPaused,
            pauseHint: pauseHint(isPaused: isPaused, pendingCount: waiting),
            pendingText: waiting > 0 ? "\(waiting) new" : nil,
            countText: shownCount == totalCount
                ? CountText.count(totalCount, "request")
                : "\(shownCount) of \(CountText.count(totalCount, "request"))",
            canClear: totalCount > 0 || pendingCount > 0
        )
    }

    static func title(for filter: NetworkRequestFilter) -> String {
        switch filter {
        case .all: "All"
        case .failed: "Failed"
        case .slow: "Slow"
        }
    }

    private static func pauseHint(isPaused: Bool, pendingCount: Int) -> String {
        guard isPaused else { return "Pause: freeze the list to read it. New requests wait and appear when you resume." }
        guard pendingCount > 0 else { return "Resume the list" }
        return "Resume and show \(CountText.count(pendingCount, "new request"))"
    }
}
