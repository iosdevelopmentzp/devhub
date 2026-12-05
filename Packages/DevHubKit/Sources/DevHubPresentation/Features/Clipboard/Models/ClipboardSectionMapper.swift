import Foundation
import DevHubDomain
import DevHubUI

enum ClipboardSectionMapper {
    static let pinnedID = "pinned"

    static func sections(items: [ClipboardItem], kind: ClipboardKindFilter, query: String, now: Date, calendar: Calendar) -> [ClipboardSectionModel] {
        let visible = ClipboardRetentionPolicy.ordered(items).filter { kind.matches($0.kind) && matches($0, query: query) }
        let pinned = visible.filter(\.isPinned)
        let history = visible.filter { $0.isPinned == false }
        var sections: [ClipboardSectionModel] = []
        if pinned.isEmpty == false {
            sections.append(ClipboardSectionModel(id: pinnedID, title: "Pinned", rows: pinned.map(ClipboardRowMapper.model)))
        }
        let days = Dictionary(grouping: history) { calendar.startOfDay(for: $0.copiedAt) }
        for day in days.keys.sorted(by: >) {
            let rows = (days[day] ?? []).map(ClipboardRowMapper.model)
            sections.append(ClipboardSectionModel(id: "day-\(Int(day.timeIntervalSince1970))", title: DayLabel.text(for: day, now: now, calendar: calendar), rows: rows))
        }
        return sections
    }

    static func matches(_ item: ClipboardItem, query: String) -> Bool {
        let query = query.trimmingCharacters(in: .whitespaces)
        guard query.isEmpty == false else { return true }
        let fields = [item.text, item.pinName, item.sourceApp?.name].compactMap { $0 }
        return fields.contains { $0.localizedCaseInsensitiveContains(query) }
    }
}
