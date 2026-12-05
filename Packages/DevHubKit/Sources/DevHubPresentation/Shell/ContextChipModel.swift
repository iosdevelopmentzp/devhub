import Foundation
import DevHubDomain
import DevHubUI

struct ContextChipModel: Equatable {
    var title: String
    var icon: String
    var tint: Tint
    var operation: String?
    var hint: String

    static let preview = ContextChipModel(
        title: "feature/ABC-123-short-title",
        icon: WorkContextLabelMapper.mainIcon,
        tint: .secondary,
        operation: nil,
        hint: "feature/ABC-123-short-title. Main checkout: ~/Projects/example-app. Home, Git, scripts and the palette work here. Click to choose another checkout."
    )
}
