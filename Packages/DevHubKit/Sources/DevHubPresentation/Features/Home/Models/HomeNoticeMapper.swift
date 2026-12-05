import Foundation
import DevHubUI

enum HomeNoticeMapper {
    static func crash(_ text: String) -> HomeNoticeModel {
        HomeNoticeModel(
            text: text,
            systemImage: "exclamationmark.octagon.fill",
            tint: .red,
            actionTitle: "Copy for a Bug Report",
            actionHint: "Copies the crash report with paths, user and project names replaced",
            dismissHint: "Hide this crash until the next one"
        )
    }

    static func configIssues(count: Int) -> HomeNoticeModel {
        HomeNoticeModel(
            text: ConfigIssueRowMapper.title(count: count),
            systemImage: "exclamationmark.triangle.fill",
            tint: .red,
            actionTitle: "Reload",
            actionHint: "Read the .devhub folders again",
            dismissHint: nil
        )
    }
}
