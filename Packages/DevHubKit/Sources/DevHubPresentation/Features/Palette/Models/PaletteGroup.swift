import Foundation
import DevHubDomain
import DevHubUI

struct PaletteGroup: Identifiable, Equatable {
    static let recentTitle = "Recent"

    let title: String
    let items: [PaletteItem]

    var id: String {
        title
    }
}
