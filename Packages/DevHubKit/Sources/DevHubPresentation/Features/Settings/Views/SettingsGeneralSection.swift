import SwiftUI
import DevHubDomain
import DevHubUI

struct SettingsGeneralSection: View {
    @Environment(SettingsStore.self) private var settings

    var body: some View {
        @Bindable var settings = settings
        SettingsSection("General", footer: nil) {
            VStack(alignment: .leading, spacing: Space.xs) {
                SettingsToggleRow("Launch at login", detail: nil, isOn: launchAtLogin)
                if let error = settings.loginItemError {
                    Text(error)
                        .font(Typo.meta)
                        .foregroundStyle(Tint.orange.color)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            SettingsRow("Window", detail: nil) {
                Picker("Window", selection: $settings.values.windowMode) {
                    ForEach(WindowMode.allCases, id: \.self) { mode in
                        Text(WindowModeText.title(for: mode)).tag(mode)
                    }
                }
                .labelsHidden()
                .fixedSize()
            }
            .hint(WindowModeText.hint(for: settings.values.windowMode))
            SettingsToggleRow("Show Dock icon", detail: nil, isOn: $settings.values.showDockIcon)
                .disabled(settings.values.windowMode == .window)
                .hint(settings.values.windowMode == .window ? "A normal window always has a Dock icon" : nil)
            SettingsRow("Open DevHub from anywhere", detail: nil) {
                Picker("Open DevHub from anywhere", selection: $settings.values.globalShortcut) {
                    ForEach(GlobalShortcut.allCases, id: \.self) { shortcut in
                        Text(shortcut.title).tag(shortcut)
                    }
                }
                .labelsHidden()
                .fixedSize()
            }
            .hint(WindowModeText.shortcutHint(for: settings.values.windowMode))
            SettingsToggleRow("Keep the Mac awake during builds", detail: nil, isOn: $settings.values.keepsAwakeDuringBuilds)
                .hint("The Mac does not go to sleep while a build runs. It can sleep again 30 seconds after the build ends. The display follows Keep Display On of the Keep awake chip on Home.")
            SettingsToggleRow("Keep the Mac awake during test runs", detail: nil, isOn: $settings.values.keepsAwakeDuringTests)
                .hint("The Mac does not go to sleep while tests run. It can sleep again 30 seconds after the run ends. The display follows Keep Display On of the Keep awake chip on Home.")
            SettingsToggleRow("Keep the Mac awake while an AI session works", detail: nil, isOn: $settings.values.keepsAwakeWhileAIWorks)
                .hint("The Mac does not go to sleep while a Claude Code or Copilot session works. A session that waits for you does not count. The display follows Keep Display On of the Keep awake chip on Home.")
            SettingsToggleRow("Syntax colours in diffs", detail: nil, isOn: $settings.values.diffSyntaxColors)
                .hint("Swift code in every diff (requests, Git changes, commits, stashes) gets the colours of the Xcode light theme: keywords, types, strings, numbers, comments, attributes and directives.")
        }
    }

    private var launchAtLogin: Binding<Bool> {
        Binding(
            get: { settings.launchesAtLogin },
            set: { settings.setLaunchAtLogin($0) }
        )
    }
}

#Preview {
    SettingsGeneralSection()
        .padding()
        .previewEnvironment()
}
