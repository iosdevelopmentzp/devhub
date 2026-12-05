import SwiftUI
import DevHubDomain
import DevHubUI

struct ClipboardSettingsMenu: View {
    let settings: ClipboardSettings
    let runningApps: [ClipboardSourceApp]
    let onKeepDays: (Int) -> Void
    let onMemoryOnly: (Bool) -> Void
    let onIgnore: (ClipboardSourceApp) -> Void
    let onStopIgnoring: (String) -> Void

    var body: some View {
        Menu {
            Picker("Keep For", selection: Binding(get: { settings.storage.keepDays }, set: onKeepDays)) {
                ForEach(ClipboardStorage.keepDayChoices, id: \.self) { days in
                    Text(ClipboardText.keep(days: days)).tag(days)
                }
            }
            Toggle("Keep the History in Memory Only", isOn: Binding(get: { settings.storage.isMemoryOnly }, set: onMemoryOnly))
            Divider()
            Menu("Ignored Apps") {
                Text(ClipboardText.ignoreNote)
                ForEach(settings.ignoredApps) { app in
                    Button(app.name, systemImage: "checkmark") { onStopIgnoring(app.bundleID) }
                }
                Divider()
                Menu("Ignore a Running App") {
                    ForEach(addableApps) { app in
                        Button(app.name) { onIgnore(app) }
                    }
                }
                .disabled(addableApps.isEmpty)
            }
            Divider()
            Text(ClipboardText.storage(settings.storage))
            Text(ClipboardText.screenshotNote)
        } label: {
            Image(systemName: "slider.horizontal.3")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.secondary)
                .frame(width: IconButton.side, height: IconButton.side)
                .contentShape(Rectangle())
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .frame(width: IconButton.side, height: IconButton.side)
        .hint("Keep time, memory only and ignored apps")
    }

    private var addableApps: [ClipboardSourceApp] {
        runningApps.filter { settings.ignoredAppIDs.contains($0.bundleID) == false }
    }
}

#Preview {
    ClipboardSettingsMenu(settings: .initial, runningApps: [ClipboardSourceApp(bundleID: "com.apple.dt.Xcode", name: "Xcode")], onKeepDays: { _ in }, onMemoryOnly: { _ in }, onIgnore: { _ in }, onStopIgnoring: { _ in })
        .padding()
}
