import Foundation
import DevHubDomain
import DevHubUI

enum AISessionSectionsMapper {
    static let activeTitle = "Active"
    static let favoritesTitle = "Favorites"

    static func sections(for sessions: [AISession], favorites: Set<AISession.ID>, activities: [AIActivity.ID: AIActivity]) -> [AISessionSection] {
        let active = activeSessions(in: sessions, activities: activities)
        let activeIDs = Set(active.map(\.id))
        let rest = sessions.filter { activeIDs.contains($0.id) == false }
        let pinned = rest.filter { favorites.contains($0.id) }
        let others = rest.filter { favorites.contains($0.id) == false }
        return activeSection(for: active, favorites: favorites, activities: activities)
            + favoriteSection(for: pinned, activities: activities)
            + daySections(for: others, activities: activities)
    }

    private static func activeSessions(in sessions: [AISession], activities: [AIActivity.ID: AIActivity]) -> [AISession] {
        let waiting = sessions.filter { activities[$0.id]?.state.needsUser == true }
        let working = sessions.filter { activities[$0.id]?.state == .working }
        return waiting + working
    }

    private static func activeSection(for sessions: [AISession], favorites: Set<AISession.ID>, activities: [AIActivity.ID: AIActivity]) -> [AISessionSection] {
        guard sessions.isEmpty == false else { return [] }
        let waits = sessions.contains { activities[$0.id]?.state.needsUser == true }
        let section = AISessionSection(
            title: activeTitle,
            systemImage: waits ? "hand.raised.fill" : "bolt.fill",
            iconTint: waits ? .orange : .blue,
            detail: "\(sessions.count)",
            rows: sessions.map { AISessionRowMapper.model(for: $0, isFavorite: favorites.contains($0.id), activity: activities[$0.id]) }
        )
        return [section]
    }

    private static func favoriteSection(for sessions: [AISession], activities: [AIActivity.ID: AIActivity]) -> [AISessionSection] {
        guard sessions.isEmpty == false else { return [] }
        let section = AISessionSection(
            title: favoritesTitle,
            systemImage: "star.fill",
            iconTint: .yellow,
            detail: "\(sessions.count)",
            rows: sessions.map { AISessionRowMapper.model(for: $0, isFavorite: true, activity: activities[$0.id]) }
        )
        return [section]
    }

    private static func daySections(for sessions: [AISession], activities: [AIActivity.ID: AIActivity]) -> [AISessionSection] {
        let calendar = Calendar.current
        let groups = Dictionary(grouping: sessions) { calendar.startOfDay(for: $0.updatedAt) }
        return groups.keys.sorted(by: >).map { day in
            AISessionSection(
                title: dayTitle(day, calendar: calendar),
                systemImage: nil,
                iconTint: .secondary,
                detail: nil,
                rows: (groups[day] ?? []).map { AISessionRowMapper.model(for: $0, isFavorite: false, activity: activities[$0.id]) }
            )
        }
    }

    private static func dayTitle(_ day: Date, calendar: Calendar) -> String {
        if calendar.isDateInToday(day) { return "Today" }
        if calendar.isDateInYesterday(day) { return "Yesterday" }
        return day.formatted(.dateTime.weekday(.wide).day().month(.wide))
    }
}
