import Foundation

package protocol SleepPreventing: Sendable {
    func preventSleep(reason: String, keepsDisplayOn: Bool) throws
    func allowSleep()
}
