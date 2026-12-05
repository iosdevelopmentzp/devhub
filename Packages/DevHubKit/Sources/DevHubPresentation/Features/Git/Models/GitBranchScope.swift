import Foundation

enum GitBranchScope: String, CaseIterable {
    case all
    case mine

    var title: String {
        switch self {
        case .all: "All"
        case .mine: "Mine"
        }
    }
}
