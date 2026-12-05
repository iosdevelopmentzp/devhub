import Foundation

struct AILaunchCardAttachment: Identifiable, Equatable {
    let id: String
    var title: String
    var detail: String
    var icon: String
    var isOn: Bool
}
