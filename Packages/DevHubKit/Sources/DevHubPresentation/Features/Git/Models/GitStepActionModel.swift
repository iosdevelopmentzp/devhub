import Foundation

struct GitStepActionModel: Identifiable, Equatable {
    let id: GitStepAction
    var title: String
    var systemImage: String
    var hint: String
    var isDisabled: Bool
}
