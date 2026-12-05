import SwiftUI
import DevHubDomain
import DevHubUI

struct SettingsView: View {
    @Environment(SettingsStore.self) private var settings
    @Environment(XcodeSelectionStore.self) private var xcodes
    @Environment(\.codeHostWords) private var words

    var body: some View {
        ScrollViewReader { proxy in
            VStack(spacing: 0) {
                SettingsAnchorBar(words: words) { section in
                    withAnimation(Motion.standard) {
                        proxy.scrollTo(section, anchor: .top)
                    }
                }
                Divider()
                ScrollView {
                    VStack(alignment: .leading, spacing: Space.xl) {
                        ForEach(SettingsSectionID.allCases) { section in
                            content(for: section)
                                .id(section)
                        }
                    }
                    .padding(.horizontal, Space.gutter)
                    .padding(.vertical, Space.l)
                    .contentColumn(maxWidth: Space.readingMaxWidth)
                }
            }
        }
        .background(Theme.base)
        .task {
            await xcodes.refresh()
        }
    }

    @ViewBuilder
    private func content(for section: SettingsSectionID) -> some View {
        switch section {
        case .general:
            SettingsGeneralSection()
        case .notifications:
            NotificationsSection()
        case .usage:
            SettingsUsageSection()
        case .requests:
            SettingsRequestsSection()
        case .projects:
            SettingsProjectsSection()
        case .config:
            VStack(alignment: .leading, spacing: Space.xl) {
                ProjectConfigSection()
                GlobalConfigSection()
            }
        case .tools:
            tools
        case .tickets:
            tickets
        case .git:
            git
        case .doctor:
            DoctorSection()
        case .disk:
            DiskSettingsSection()
        case .about:
            about
        }
    }

    private var tools: some View {
        @Bindable var settings = settings
        return SettingsSection("Tools", footer: nil) {
            SettingsRow("Editor", detail: nil) {
                Picker("Editor", selection: $settings.values.editor) {
                    ForEach(["Xcode", "Cursor", "VS Code", "Zed"], id: \.self) { Text($0) }
                }
                .labelsHidden()
                .fixedSize()
            }
            SettingsRow("Terminal", detail: nil) {
                Picker("Terminal", selection: $settings.values.terminal) {
                    ForEach(TerminalCommandPolicy.apps, id: \.self) { Text($0) }
                }
                .labelsHidden()
                .fixedSize()
            }
        }
    }

    private var tickets: some View {
        @Bindable var settings = settings
        return SettingsSection("Tickets", footer: "A ticket key such as ABC-2324 in a branch name or a \(words.request) title becomes a chip. With a link here, a click opens the ticket; {key} is replaced with the key. Without a link, a click copies the key. A project can set its own pattern and link with git.commitPrefix and git.ticketURL in .devhub/project.json.") {
            VStack(alignment: .leading, spacing: Space.s - 2) {
                Text("Ticket link")
                    .font(Typo.body)
                TextField("Ticket link", text: $settings.values.ticketURLTemplate, prompt: Text("https://tracker.example.com/browse/{key}"))
                    .textFieldStyle(.roundedBorder)
                    .font(Typo.mono)
                    .labelsHidden()
            }
        }
    }

    private var git: some View {
        @Bindable var settings = settings
        return SettingsSection("Git", footer: "DevHub runs Fetch once when you open the Git tab and the last fetch is older than this.") {
            SettingsRow("Fetch when the Git tab opens", detail: nil) {
                Picker("Fetch when the Git tab opens", selection: $settings.values.autoFetchMinutes) {
                    Text("Never").tag(0)
                    ForEach([5, 15, 30, 60], id: \.self) { minutes in
                        Text("If older than \(minutes) min").tag(minutes)
                    }
                }
                .labelsHidden()
                .fixedSize()
            }
        }
    }

    private var about: some View {
        SettingsSection("About", footer: nil) {
            SettingsRow("Version", detail: nil) {
                Text(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—")
                    .font(Typo.body)
                    .foregroundStyle(.secondary)
            }
            SettingsRow("Features", detail: nil) {
                Text("\(FeatureRegistry.all.count) registered")
                    .font(Typo.body)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

#Preview {
    SettingsView()
        .previewEnvironment()
}
