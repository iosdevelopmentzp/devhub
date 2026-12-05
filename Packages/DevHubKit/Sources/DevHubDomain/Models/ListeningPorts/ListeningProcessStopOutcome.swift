import Foundation

package enum ListeningProcessStopOutcome: Hashable, Sendable {
    case signalSent
    case alreadyStopped
}
