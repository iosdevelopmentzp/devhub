import Foundation
import DevHubDomain
import DevHubUI

struct PaletteRecents: Equatable {
    static let limit = 5

    private(set) var ids: [String] = []

    func adding(_ id: String) -> PaletteRecents {
        var recents = self
        recents.ids = Array(([id] + ids.filter { $0 != id }).prefix(Self.limit))
        return recents
    }
}
