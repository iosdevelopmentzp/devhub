import Foundation
import DevHubUI

enum PullRequestDetailsHeaderMapper {

    static func model(for row: PullRequestRowModel) -> PullRequestDetailsHeaderModel {
        let facts = [row.dateText, row.statsText].compactMap { $0 }
        return PullRequestDetailsHeaderModel(
            title: row.title,
            reference: row.reference,
            author: row.author,
            authorHint: row.authorHint,
            sourceBranch: row.sourceBranch,
            targetBranch: row.targetBranch,
            status: TagModel(row.iconHint, tint: row.iconTint, systemImage: row.icon, hint: "State of \(row.reference): \(row.iconHint)"),
            ticket: row.ticket,
            factsText: facts.isEmpty ? nil : facts.joined(separator: " · "),
            labels: row.labelTags.map(\.text)
        )
    }
}
