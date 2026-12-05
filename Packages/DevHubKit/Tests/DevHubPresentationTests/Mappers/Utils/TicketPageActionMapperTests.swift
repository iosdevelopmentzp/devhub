import DevHubDomain
import DevHubUI
import Foundation
import Testing
@testable import DevHubPresentation

@Suite struct TicketPageActionMapperTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    @Test func aTicketToStartShowsEveryAction() {
        let actions = TicketPageActionMapper.actions(row: row(status: "To Do", category: .toDo, isBusy: false), isWatching: false)

        #expect(actions.map(\.id) == [.addComment, .start, .assignToMe, .watch, .star, .copyBranchName, .copyLink, .openInBrowser])
        #expect(actions.map(\.title) == ["Add Comment", "Move to In Progress", "Assign to Me", "Watch", "Star", "Copy Branch Name", "Copy Link", "Open in Browser"])
        #expect(actions.allSatisfy { $0.isDisabled == false })
        #expect(actions.first { $0.id == .start }?.hint == "Move to In Progress. jira issue move ABC-123")
    }

    @Test func aStartedTicketThatYouWatchHidesStartAndWatch() {
        let actions = TicketPageActionMapper.actions(row: row(status: "In Progress", category: .inProgress, isBusy: false), isWatching: true)

        #expect(actions.map(\.id).contains(.start) == false)
        #expect(actions.map(\.id).contains(.watch) == false)
    }

    @Test func aBusyTicketDisablesTheTrackerActionsOnly() {
        let actions = TicketPageActionMapper.actions(row: row(status: "To Do", category: .toDo, isBusy: true), isWatching: false)

        #expect(actions.filter(\.isDisabled).map(\.id) == [.addComment, .start, .assignToMe, .watch])
    }

    @Test func withoutARowOnlyAddCommentShows() {
        let actions = TicketPageActionMapper.actions(row: nil, isWatching: false)

        #expect(actions.map(\.id) == [.addComment])
    }

    @Test func withoutALinkTheBrowserActionIsDisabledAndCopyLinkHides() {
        var model = row(status: "To Do", category: .toDo, isBusy: false)
        model.url = nil

        let actions = TicketPageActionMapper.actions(row: model, isWatching: false)

        #expect(actions.map(\.id).contains(.copyLink) == false)
        #expect(actions.first { $0.id == .openInBrowser }?.isDisabled == true)
    }

    @Test func aStarredTicketOffersUnstar() {
        let model = TicketRowMapper.model(for: issue(status: "To Do", category: .toDo), settings: .standard, isBusy: false, isStarred: true, canAssignToMe: false, canWatch: false, now: now)

        let star = TicketPageActionMapper.actions(row: model, isWatching: false).first { $0.id == .star }

        #expect(star?.title == "Unstar")
        #expect(star?.systemImage == "star.slash")
    }

    @Test func addCommentKeepsItsTitleLongest() {
        let actions = TicketPageActionMapper.actions(row: row(status: "To Do", category: .toDo, isBusy: false), isWatching: false)

        #expect(actions.first?.priority == actions.map(\.priority).max())
        #expect(actions.first { $0.id == .copyLink }?.priority == actions.map(\.priority).min())
    }

    private func row(status: String, category: IssueStatusCategory, isBusy: Bool) -> TicketRowModel {
        TicketRowMapper.model(for: issue(status: status, category: category), settings: .standard, isBusy: isBusy, isStarred: false, canAssignToMe: true, canWatch: true, now: now)
    }

    private func issue(status: String, category: IssueStatusCategory) -> TrackerIssue {
        TrackerIssue(
            key: "ABC-123",
            summary: "Login button stays disabled",
            status: status,
            statusCategory: category,
            type: "Bug",
            priority: nil,
            assignee: nil,
            url: URL(string: "https://jira.example.com/browse/ABC-123"),
            updatedAt: nil
        )
    }
}
