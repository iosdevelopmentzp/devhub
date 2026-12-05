import Foundation
import DevHubDomain

struct ScreenStateFlags: Equatable {
    var isDisplayAsleep = false
    var isLocked = false
    var isSessionInactive = false

    var state: ScreenState {
        if isLocked || isSessionInactive {
            return .locked
        }
        return isDisplayAsleep ? .displayAsleep : .active
    }
}
