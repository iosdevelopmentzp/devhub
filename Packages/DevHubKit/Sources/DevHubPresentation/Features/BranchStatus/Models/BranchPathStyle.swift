import Foundation
import DevHubUI

enum BranchPathStyle: Hashable, CaseIterable {
    case full
    case compact
    case marks

    var flowStyle: FlowStepsStyle {
        switch self {
        case .full: .regular
        case .compact: .compact
        case .marks: .marks
        }
    }
}
