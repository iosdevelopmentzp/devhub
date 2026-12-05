import Foundation
import DevHubDomain
import DevHubUI

struct BuildSourceNoteModel: Equatable {
    var text: String
    var hint: String

    static let preview = BuildSourceNoteModel(
        text: "Built from Worktree · feature/ABC-123-short-title (not the context)",
        hint: "Build & Run from a row builds that checkout once. ⌘R builds Context · main again."
    )
}
