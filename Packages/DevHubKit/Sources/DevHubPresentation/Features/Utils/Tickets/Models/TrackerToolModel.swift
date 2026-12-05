import Foundation
import DevHubDomain
import DevHubUI

struct TrackerToolModel: Equatable {
    var icon: String
    var tint: Tint
    var title: String
    var detail: String
    var command: String?
    var showsCheckAgain: Bool
    var isWorking: Bool
    var showsChip: Bool

    var chipTag: TagModel {
        TagModel(title, tint: tint, systemImage: icon, hint: detail.isEmpty ? title : "\(title): \(detail)")
    }

    static let preview = TrackerToolMapper.model(for: .notLoggedIn, isChecking: false)
}
