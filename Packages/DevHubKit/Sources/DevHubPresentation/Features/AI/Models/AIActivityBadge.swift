import Foundation
import DevHubDomain
import DevHubUI

struct AIActivityBadge: Equatable {
    var tag: TagModel
    var isLive: Bool
    var turnStartedAt: Date?
}
