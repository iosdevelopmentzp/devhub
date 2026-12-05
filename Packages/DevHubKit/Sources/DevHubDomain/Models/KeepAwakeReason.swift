import Foundation

package enum KeepAwakeReason: String, CaseIterable, Hashable, Sendable {
    case manual
    case build
    case tests
    case aiSession
}
