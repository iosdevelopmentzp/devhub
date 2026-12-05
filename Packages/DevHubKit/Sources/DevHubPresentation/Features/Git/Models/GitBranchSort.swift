import Foundation

enum GitBranchSort: String, CaseIterable {
    case lastChange
    case lastVisit
    case name

    var title: String {
        switch self {
        case .lastChange: "Last Change"
        case .lastVisit: "Last Visit"
        case .name: "Name"
        }
    }

    func effective(isRemote: Bool) -> GitBranchSort {
        isRemote && self == .lastVisit ? .lastChange : self
    }

    static func options(isRemote: Bool) -> [GitBranchSort] {
        isRemote ? [.lastChange, .name] : allCases
    }
}
