import Foundation
import DevHubUI

struct KeepAwakeCardModel: Equatable {
    var isActive: Bool
    var isAwake: Bool
    var title: String
    var subtitle: String
    var systemImage: String
    var tint: Tint
    var keepsDisplayOn: Bool
    var displayTitle: String
    var displayNote: String
    var chipTitle: String
    var chipHint: String

    static let preview = KeepAwakeCardMapper.model(isActive: true, keepsDisplayOn: true)
}
