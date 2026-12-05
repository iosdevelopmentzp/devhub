import Foundation

package struct ListeningPortOwner: Hashable, Sendable {
    package enum Kind: Hashable, Sendable {
        case project
        case worktree
    }

    package var name: String
    package var path: String
    package var kind: Kind

    package init(name: String, path: String, kind: Kind) {
        self.name = name
        self.path = path
        self.kind = kind
    }
}
