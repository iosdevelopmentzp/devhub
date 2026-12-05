import SwiftUI
import DevHubDomain
import DevHubUI

struct GlobalConfigSection: View {
    @Environment(ConfigStore.self) private var config
    @Environment(AppActions.self) private var appActions

    var body: some View {
        let layer = config.globalLayer
        SettingsSection("Global config folder", footer: "Actions, scripts and tabs in this folder appear in every project. An item with the same id in a project folder wins.") {
            HStack(spacing: Space.s) {
                Text(layer.directory.abbreviatingHome)
                    .font(Typo.mono)
                    .foregroundStyle(layer.exists ? .primary : .secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .copyOnClick(layer.directory, label: layer.directory.abbreviatingHome)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if layer.exists {
                    Button("Reveal", systemImage: "folder") {
                        appActions.openInFinder(path: layer.directory)
                    }
                    .controlSize(.small)
                    .fixedSize()
                } else {
                    Text("not created")
                        .font(Typo.meta)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}

#Preview {
    GlobalConfigSection()
        .padding()
        .previewEnvironment()
}
