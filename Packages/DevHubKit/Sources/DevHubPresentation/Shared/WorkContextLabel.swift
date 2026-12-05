import Foundation
import DevHubDomain
import DevHubUI

struct WorkContextLabel: Equatable {
    var name: String
    var icon: String
    var tint: Tint
    var isWorktree: Bool
    var target: String
    var sentence: String
    var hint: String
}
