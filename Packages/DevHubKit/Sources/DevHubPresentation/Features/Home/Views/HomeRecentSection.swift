import SwiftUI
import DevHubDomain
import DevHubUI

struct HomeRecentSection: View {
    @Environment(ActivityLog.self) private var activity
    @Environment(AppActions.self) private var appActions
    @Environment(\.codeHostWords) private var words

    var body: some View {
        let rows = activity.events.prefix(ActivityRowMapper.homeLimit).map { ActivityRowMapper.model(for: $0, words: words) }
        VStack(alignment: .leading, spacing: Space.s) {
            SectionHeader("Recent", count: activity.events.isEmpty ? nil : "\(activity.events.count)") {
                HStack(spacing: Space.m) {
                    Button("Show All") {
                        appActions.openNotifications()
                    }
                    .buttonStyle(LinkButtonStyle(.accent))
                    .disabled(activity.events.isEmpty)
                    Button("Clear") {
                        activity.clear()
                    }
                    .buttonStyle(LinkButtonStyle(.secondary))
                    .disabled(activity.events.isEmpty)
                }
            }
            if rows.isEmpty {
                PanelCard {
                    Text("Nothing yet")
                        .font(Typo.meta)
                        .foregroundStyle(.secondary)
                }
            } else {
                VStack(spacing: 0) {
                    ForEach(rows) { row in
                        ActivityRow(model: row) {
                            if let target = row.target {
                                appActions.open(target)
                            }
                        }
                        if row.id != rows.last?.id {
                            Divider()
                                .padding(.leading, Space.gutter + Space.l)
                        }
                    }
                }
                .padding(.vertical, Space.xs)
                .background(CardBackground())
            }
        }
    }
}

#Preview {
    HomeRecentSection()
        .padding(Space.gutter)
        .previewEnvironment()
}
