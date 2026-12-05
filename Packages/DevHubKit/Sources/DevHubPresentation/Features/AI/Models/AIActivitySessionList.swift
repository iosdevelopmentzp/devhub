import Foundation
import DevHubDomain
import DevHubUI

struct AIActivitySessionList: Equatable {
    var sections: [AISessionSection]
    var scopedCount: Int
    var visibleCount: Int
    var activityText: String?

    static let empty = AIActivitySessionList(sections: [], scopedCount: 0, visibleCount: 0, activityText: nil)
}
