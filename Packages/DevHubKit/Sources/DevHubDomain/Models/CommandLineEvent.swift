import Foundation

package enum CommandLineEvent: Hashable, Sendable {
    case output([String])
    case exited(Int32)
}
