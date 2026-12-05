import SwiftUI
import DevHubDomain
import DevHubUI

struct SettingsUsageSection: View {
    @Environment(SettingsStore.self) private var settings

    var body: some View {
        @Bindable var settings = settings
        SettingsSection("AI usage", footer: AITextPlaceText.footer) {
            SettingsRow("Show usage for", detail: nil) {
                Picker("Show usage for", selection: $settings.values.usageProviders) {
                    ForEach(UsageProviders.allCases, id: \.self) { providers in
                        Text(UsageProvidersText.title(for: providers)).tag(providers)
                    }
                }
                .labelsHidden()
                .fixedSize()
            }
            .hint("Which plan limits the usage chip and the menu bar show. DevHub reads only the chosen providers. Off: DevHub reads no token and calls neither api.anthropic.com nor api.github.com.")
            SettingsToggleRow("Show usage in the header", detail: nil, isOn: $settings.values.showUsageStrip)
            SettingsToggleRow("Show session usage in the menu bar", detail: nil, isOn: $settings.values.showUsageInMenuBar)
                .hint("The used percent of the first limit of the first chosen provider, next to the menu bar icon")
            SettingsToggleRow("Track Claude Code and Copilot CLI sessions", detail: nil, isOn: $settings.values.tracksAISessions)
                .hint("DevHub reads the session files of Claude Code and Copilot CLI in your home folder. The AI tab then shows which session works or waits for you, and a notification comes when a session needs you. Off: DevHub stops reading these files")
            SettingsToggleRow("Show a waiting AI session on the menu bar icon", detail: nil, isOn: $settings.values.showsWaitingAIInMenuBar)
                .disabled(settings.values.tracksAISessions == false)
                .hint("An orange dot on the menu bar icon while a session needs a permission or an answer")
            SettingsRow("Write with AI and Explain use", detail: nil) {
                Picker("Write with AI and Explain use", selection: $settings.values.aiTextProvider) {
                    ForEach(AIProvider.allCases, id: \.self) { provider in
                        Text(AISessionRowMapper.toolTitle(for: provider)).tag(provider)
                    }
                }
                .labelsHidden()
                .fixedSize()
            }
            .hint("The tool for commit messages, new requests and Explain. DevHub runs it once with -p and reads its answer. The arrow next to each button picks the other tool for one run. ai.textCommands in .devhub/project.json changes the command.")
            ForEach(AITextPlace.allCases, id: \.self) { place in
                SettingsToggleRow(AITextPlaceText.fullContextTitle(for: place), detail: nil, isOn: fullContext(place))
            }
        }
    }

    private func fullContext(_ place: AITextPlace) -> Binding<Bool> {
        Binding(
            get: { settings.values.usesFullContext(place) },
            set: { settings.values.setFullContext(place, $0) }
        )
    }
}

#Preview {
    SettingsUsageSection()
        .padding()
        .previewEnvironment()
}
