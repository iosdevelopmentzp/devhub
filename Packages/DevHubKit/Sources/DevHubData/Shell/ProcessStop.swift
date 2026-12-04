import Foundation
import DevHubDomain

enum ProcessStop: Sendable {
    case terminate
    case interrupt
    case terminateGroup
}
