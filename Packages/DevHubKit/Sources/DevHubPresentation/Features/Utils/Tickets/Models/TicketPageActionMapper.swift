import Foundation
import DevHubDomain
import DevHubUI

enum TicketPageActionMapper {
    static func actions(row: TicketRowModel?, isWatching: Bool) -> [TicketPageActionModel] {
        let isBusy = row?.isBusy == true
        var actions = [
            TicketPageActionModel(id: .addComment, title: "Add Comment", systemImage: "text.bubble", hint: "Write a comment. jira issue comment add", priority: 7, isDisabled: isBusy)
        ]
        guard let row else { return actions }
        if row.canStart {
            actions.append(TicketPageActionModel(id: .start, title: row.startTitle, systemImage: "play.fill", hint: "\(row.startTitle). jira issue move \(row.key)", priority: 6, isDisabled: isBusy))
        }
        if row.canAssignToMe {
            actions.append(TicketPageActionModel(id: .assignToMe, title: "Assign to Me", systemImage: "person.crop.circle.badge.checkmark", hint: "jira issue assign", priority: 5, isDisabled: isBusy))
        }
        if row.canWatch && isWatching == false {
            actions.append(TicketPageActionModel(id: .watch, title: "Watch", systemImage: "eye", hint: "Get Jira mail about this ticket. jira issue watch", priority: 4, isDisabled: isBusy))
        }
        actions.append(TicketPageActionModel(id: .star, title: row.starTitle, systemImage: row.isStarred ? "star.slash" : "star", hint: row.starHint, priority: 3, isDisabled: false))
        actions.append(TicketPageActionModel(id: .copyBranchName, title: "Copy Branch Name", systemImage: "arrow.triangle.branch", hint: "Copy the branch name \(row.branchName)", priority: 2, isDisabled: false))
        if let url = row.url {
            actions.append(TicketPageActionModel(id: .copyLink, title: "Copy Link", systemImage: "link", hint: url.absoluteString, priority: 1, isDisabled: false))
        }
        actions.append(TicketPageActionModel(id: .openInBrowser, title: "Open in Browser", systemImage: "safari", hint: "Open \(row.key) in the browser", priority: 2, isDisabled: row.url == nil))
        return actions
    }
}
