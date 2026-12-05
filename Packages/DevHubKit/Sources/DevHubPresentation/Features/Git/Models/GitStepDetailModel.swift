import Foundation

struct GitStepDetailModel: Equatable {
    enum Content: Equatable {
        case actions(text: String, [GitStepActionModel])
        case request
        case checks
        case note(String)
    }

    let stepID: String
    var content: Content

    static let preview = GitStepDetailModel(
        stepID: "changes",
        content: .actions(
            text: "3 changed files",
            [GitStepActionModel(id: .showChanges, title: "Show Changes", systemImage: "list.bullet", hint: "Open the Changes section", isDisabled: false)]
        )
    )
}
