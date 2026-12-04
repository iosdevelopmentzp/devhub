import SwiftUI
import DevHubDomain
import DevHubUI

struct DiskSettingsSection: View {
    @Environment(AppActions.self) private var appActions

    var body: some View {
        Section {
            LabeledContent("Free up disk space") {
                Button("Open Disk") {
                    appActions.openUtility(.disk)
                }
                .controlSize(.small)
                .fixedSize()
            }
        } header: {
            Text("Disk")
        } footer: {
            Text("Utils → Disk scans the Xcode, simulator and package manager folders and deletes what you select.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

#Preview {
    Form {
        DiskSettingsSection()
    }
    .formStyle(.grouped)
    .previewEnvironment()
}
