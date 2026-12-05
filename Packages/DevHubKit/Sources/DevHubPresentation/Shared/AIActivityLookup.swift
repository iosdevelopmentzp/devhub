import Foundation
import DevHubDomain

@MainActor
protocol AIActivityLookup: AnyObject {
    var activities: [AIActivity] { get }
    var workingCount: Int { get }
    var waitingCount: Int { get }
    func activity(id: AIActivity.ID) -> AIActivity?
}
