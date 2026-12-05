import Foundation

package enum GitOperation: Hashable, Sendable {
    case rebase
    case merge
    case cherryPick

    package var name: String {
        switch self {
        case .rebase: "rebase"
        case .merge: "merge"
        case .cherryPick: "cherry-pick"
        }
    }
}
