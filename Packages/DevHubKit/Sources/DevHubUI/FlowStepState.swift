import Foundation

package enum FlowStepState: Hashable {
    case done
    case current
    case attention
    case failed
    case idle
    case unknown
}
