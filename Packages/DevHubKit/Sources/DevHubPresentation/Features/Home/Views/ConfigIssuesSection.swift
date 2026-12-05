import SwiftUI
import DevHubDomain
import DevHubUI

struct ConfigIssuesSection: View {
    @Environment(ConfigStore.self) private var config

    var body: some View {
        let issues = config.issues
        if issues.isEmpty == false {
            HomeNoticeBar(model: HomeNoticeMapper.configIssues(count: issues.count), onAction: reload, onDismiss: nil) {
                VStack(alignment: .leading, spacing: Space.s) {
                    ForEach(issues.map(ConfigIssueRowMapper.model(for:))) { row in
                        VStack(alignment: .leading, spacing: Space.xs / 2) {
                            Text(row.location)
                                .font(Typo.mono.weight(.semibold))
                            Text(row.message)
                                .font(Typo.meta)
                                .foregroundStyle(.secondary)
                                .textSelection(.enabled)
                        }
                    }
                }
                .padding(.leading, Space.l + Space.s)
            }
        }
    }

    private func reload() {
        Task { await config.reload() }
    }
}

#Preview {
    ConfigIssuesSection()
        .padding()
        .previewEnvironment()
}
