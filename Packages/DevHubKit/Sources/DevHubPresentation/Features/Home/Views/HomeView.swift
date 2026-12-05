import SwiftUI
import DevHubDomain
import DevHubUI

struct HomeView: View {
    @Environment(AppCrashStore.self) private var appCrash

    @State private var width: CGFloat = 0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.l) {
                if let notice = appCrash.notice {
                    HomeNoticeBar(
                        model: HomeNoticeMapper.crash(notice),
                        onAction: { Task { await appCrash.copy() } },
                        onDismiss: { appCrash.dismiss() }
                    ) {
                        EmptyView()
                    }
                }
                ConfigIssuesSection()
                HomeSummaryHeader()
                HomeTodaySection()
                HomeActionsSection(width: width)
                HomeRecentSection()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .onGeometryChange(for: CGFloat.self) { proxy in
                proxy.size.width
            } action: { newWidth in
                width = newWidth
            }
            .padding(Space.gutter)
        }
    }
}

#Preview {
    HomeView()
        .previewEnvironment()
}
