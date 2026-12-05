import Foundation
import DevHubDomain

struct MockSleepPreventer: SleepPreventing {

    func preventSleep(reason: String, keepsDisplayOn: Bool) throws {}

    func allowSleep() {}
}
