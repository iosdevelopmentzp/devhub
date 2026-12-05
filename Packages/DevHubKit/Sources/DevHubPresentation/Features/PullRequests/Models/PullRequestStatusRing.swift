import Foundation
import DevHubUI

struct PullRequestStatusRing: Equatable {
    var fraction: Double
    var tint: Tint
    var systemImage: String?
    var isLive: Bool
    var hint: String
}
