import Foundation
import DevHubDomain
import DevHubUI

struct NetworkToolbarModel: Equatable {
    struct FilterOption: Identifiable, Equatable {
        let id: NetworkRequestFilter
        var title: String
    }

    var filters: [FilterOption]
    var isPaused: Bool
    var pauseHint: String
    var pendingText: String?
    var countText: String
    var canClear: Bool
}
