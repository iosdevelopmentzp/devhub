import Foundation
import DevHubDomain
import DevHubUI

enum PullRequestCompactRowMapper {

    static func model(for request: PullRequestSummary, row: PullRequestRowModel, context: PullRequestRowContext) -> PullRequestCompactRowModel {
        PullRequestCompactRowModel(
            id: row.id,
            reference: row.reference,
            title: row.title,
            isNew: row.isNew,
            avatarName: row.avatarName,
            stateTag: row.stateTag,
            signals: signals(for: request, words: context.words),
            author: context.scope == .mine ? "" : request.author,
            authorTint: row.authorTint,
            status: row.status,
            pipelineURL: row.pipelineURL,
            webURL: row.webURL,
            linkText: row.linkText
        )
    }

    static func signals(for request: PullRequestSummary, words: CodeHostWords) -> [TagModel] {
        guard request.state == .opened else { return [] }
        var signals: [TagModel] = []
        if request.hasConflicts {
            signals.append(.icon("exclamationmark.triangle.fill", tint: .red, hint: PullRequestTagMapper.conflictsTag(targetBranch: request.targetBranch, words: words).hint))
        }
        if request.isAutoMergeEnabled {
            signals.append(.icon("clock.badge.checkmark", tint: .secondary, hint: "Merges when \(words.checksPass)"))
        }
        return signals
    }
}
