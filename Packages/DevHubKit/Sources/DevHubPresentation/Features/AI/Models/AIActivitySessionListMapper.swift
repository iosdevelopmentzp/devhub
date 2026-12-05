import Foundation
import DevHubDomain
import DevHubUI

enum AIActivitySessionListMapper {
    static func list(scoped: [AISession], visible: [AISession], favorites: Set<AISession.ID>, activities: [AIActivity]) -> AIActivitySessionList {
        let byID = Dictionary(activities.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let states = visible.compactMap { byID[$0.id]?.state }
        return AIActivitySessionList(
            sections: AISessionSectionsMapper.sections(for: visible, favorites: favorites, activities: byID),
            scopedCount: scoped.count,
            visibleCount: visible.count,
            activityText: AIActivitySummaryText.text(working: states.count { $0 == .working }, waiting: states.count(where: \.needsUser))
        )
    }
}
