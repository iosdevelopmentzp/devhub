import Foundation
import DevHubDomain
import DevHubUI

enum TicketRowMapper {
    static let labelLimit = 2

    static func model(for issue: TrackerIssue, settings: TrackerSettings, isBusy: Bool, isStarred: Bool, canAssignToMe: Bool, canWatch: Bool, now: Date) -> TicketRowModel {
        let sameStatus = { (status: String) in status.caseInsensitiveCompare(issue.status) == .orderedSame }
        let priority = issue.priority.map(priorityTag)
        let due = dueTag(for: issue.dueDate, isDone: issue.statusCategory == .done, now: now)
        let showsDue = isOverdue(issue.dueDate, isDone: issue.statusCategory == .done, now: now)
        let showsPriority = issue.priority.map(isHighPriority) == true
        return TicketRowModel(
            id: issue.key,
            key: issue.key,
            summary: issue.summary,
            typeIcon: typeIcon(issue.type),
            typeTint: typeTint(issue.type),
            typeHint: issue.type.isEmpty ? "Ticket" : issue.type,
            statusTag: statusTag(issue.status, category: issue.statusCategory),
            attentionTags: [showsPriority ? priority : nil, showsDue ? due : nil].compactMap { $0 },
            factTags: [showsPriority ? nil : priority, showsDue ? nil : due].compactMap { $0 } + labelTags(issue.labels) + assigneeTags(issue.assignee),
            updatedText: issue.updatedAt.map { "updated " + $0.relativeDescription },
            url: issue.url,
            branchName: TrackerBranchPolicy.branchName(for: issue, format: settings.branchFormat),
            startTitle: "Move to \(settings.startStatus)",
            canStart: issue.statusCategory != .done && sameStatus(settings.startStatus) == false,
            moveTargets: settings.statuses.filter { sameStatus($0) == false },
            isBusy: isBusy,
            isStarred: isStarred,
            starTitle: TicketsText.starTitle(isStarred: isStarred),
            starHint: TicketsText.starHint(isStarred: isStarred),
            canAssignToMe: canAssignToMe,
            canUnassign: issue.assignee != nil,
            canWatch: canWatch,
            keyAndSummary: issue.summary.isEmpty ? issue.key : "\(issue.key) \(issue.summary)"
        )
    }

    static func statusTag(_ status: String, category: IssueStatusCategory) -> TagModel {
        TagModel(status.isEmpty ? "Unknown" : status, tint: statusTint(category), systemImage: statusIcon(category), hint: "Status in the tracker")
    }

    static func priorityTag(_ priority: String) -> TagModel {
        TagModel(priority, tint: isHighPriority(priority) ? priorityTint(priority) : .secondary, systemImage: "flag", hint: "Priority")
    }

    static func isHighPriority(_ priority: String) -> Bool {
        let tint = priorityTint(priority)
        return tint == .red || tint == .orange
    }

    static func isOverdue(_ date: Date?, isDone: Bool, now: Date) -> Bool {
        guard let date, isDone == false else { return false }
        return date < Calendar.current.startOfDay(for: now)
    }

    static func assigneeTags(_ assignee: String?) -> [TagModel] {
        guard let assignee, assignee.isEmpty == false else { return [] }
        return [TagModel(assignee, tint: .secondary, systemImage: "person", hint: "Assignee")]
    }

    static func labelTags(_ labels: [String]) -> [TagModel] {
        var tags = labels.prefix(labelLimit).map { TagModel($0, tint: .secondary, systemImage: "tag", hint: "Label") }
        let rest = labels.dropFirst(labelLimit)
        guard rest.isEmpty == false else { return tags }
        tags.append(TagModel("+\(rest.count)", tint: .secondary, hint: rest.joined(separator: ", ")))
        return tags
    }

    static func dueTag(for date: Date?, isDone: Bool, now: Date) -> TagModel? {
        guard let date else { return nil }
        let calendar = Calendar.current
        let text = "Due " + DayLabel.text(for: date, now: now, calendar: calendar)
        guard isDone == false else { return TagModel(text, tint: .secondary, systemImage: "calendar", hint: "Due date") }
        if calendar.isDate(date, inSameDayAs: now) {
            return TagModel(text, tint: .orange, systemImage: "calendar", hint: "Due today")
        }
        if date < calendar.startOfDay(for: now) {
            return TagModel(text, tint: .red, systemImage: "calendar.badge.exclamationmark", hint: "Overdue")
        }
        return TagModel(text, tint: .secondary, systemImage: "calendar", hint: "Due date")
    }

    static func typeIcon(_ type: String) -> String {
        let lowered = type.lowercased()
        if lowered.contains("bug") { return "ladybug" }
        if lowered.contains("story") { return "book.closed" }
        if lowered.contains("epic") { return "flag.2.crossed" }
        if lowered.contains("task") { return "checkmark.square" }
        return "doc.text"
    }

    static func typeTint(_ type: String) -> Tint {
        let lowered = type.lowercased()
        if lowered.contains("bug") { return .red }
        if lowered.contains("story") { return .green }
        if lowered.contains("epic") { return .purple }
        if lowered.contains("task") { return .blue }
        return .secondary
    }

    static func statusIcon(_ category: IssueStatusCategory) -> String {
        switch category {
        case .toDo: "circle"
        case .inProgress: "circle.lefthalf.filled"
        case .done: "checkmark.circle.fill"
        case .unknown: "questionmark.circle"
        }
    }

    static func statusTint(_ category: IssueStatusCategory) -> Tint {
        switch category {
        case .toDo: .secondary
        case .inProgress: .blue
        case .done: .green
        case .unknown: .gray
        }
    }

    static func priorityTint(_ priority: String) -> Tint {
        switch priority.lowercased() {
        case "highest", "blocker", "critical": .red
        case "high", "major": .orange
        case "low", "lowest", "minor", "trivial": .gray
        default: .secondary
        }
    }
}
