import SwiftUI
import DevHubDomain
import DevHubUI

struct DiskSettingsSection: View {
    @Environment(AppActions.self) private var appActions

    var body: some View {
        SettingsSection("Disk", footer: "Utils → Disk scans the Xcode, simulator and package manager folders and deletes what you select.") {
            SettingsRow("Free up disk space", detail: nil) {
                Button("Open Disk") {
                    appActions.openUtility(.disk)
                }
                .controlSize(.small)
                .fixedSize()
            }
        }
    }
}

#Preview {
    DiskSettingsSection()
        .padding()
        .previewEnvironment()
}
