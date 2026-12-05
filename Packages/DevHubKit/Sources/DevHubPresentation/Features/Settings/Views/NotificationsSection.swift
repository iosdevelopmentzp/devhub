import SwiftUI
import DevHubDomain
import DevHubUI

struct NotificationsSection: View {
    @Environment(SettingsStore.self) private var settings
    @Environment(Notifier.self) private var notifier
    @Environment(\.codeHostWords) private var words

    var body: some View {
        @Bindable var settings = settings
        SettingsSection("Notifications", footer: "A click on a notification opens DevHub at the place it is about. While a build runs, the menu bar icon shows a circle; after a failure it shows a red dot until you open the panel.") {
            SettingsToggleRow(
                "Notify while the panel is closed",
                detail: "The main switch. Off: no notification of the kinds below, except the script ones. Every event still goes to the Notifications list (the bell) and to Recent on Home.",
                isOn: $settings.values.notifyWhenPanelClosed
            )
            SettingsToggleRow(
                "Emoji in titles",
                detail: "A sign before the title shows the result at a glance: ✅ built, ❌ failed, 🟢 checks passed, 🔴 checks failed, 🎉 merged.",
                isOn: $settings.values.notificationEmoji
            )
            ForEach(NotificationKind.allCases, id: \.self) { kind in
                SettingsToggleRow(
                    NotificationKindText.title(for: kind, words: words),
                    detail: NotificationKindText.description(for: kind, words: words),
                    isOn: binding(for: kind)
                )
                .disabled(settings.values.notifyWhenPanelClosed == false && kind.showsWhilePanelIsOpen == false)
                if kind == .reviewReminders {
                    reminderPicker
                }
            }
            SettingsRow("Permission", detail: nil) {
                HStack(spacing: Space.s) {
                    Text(permissionText)
                        .font(Typo.meta)
                        .foregroundStyle(notifier.permission == .denied ? Tint.orange.color : .secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    if notifier.permission == .notAsked {
                        Button("Allow Notifications") {
                            Task { await notifier.requestPermission() }
                        }
                        .controlSize(.small)
                        .fixedSize()
                    }
                }
            }
        }
        .task {
            await notifier.refreshPermission()
        }
    }

    private var reminderPicker: some View {
        @Bindable var settings = settings
        return SettingsRow(
            "Remind me of a review after",
            detail: "How long a \(words.request) waits in your review queue before the reminder above. DevHub counts from the moment it first saw the \(words.request) there."
        ) {
            Picker("Remind me of a review after", selection: $settings.values.reviewReminderHours) {
                ForEach(Self.reminderChoices, id: \.hours) { choice in
                    Text(choice.title).tag(choice.hours)
                }
            }
            .labelsHidden()
            .fixedSize()
        }
        .disabled(settings.values.notifies(.reviewReminders) == false)
    }

    private static let reminderChoices: [(hours: Int, title: String)] = [
        (0, "Never"),
        (1, "1 hour"),
        (2, "2 hours"),
        (4, "4 hours"),
        (8, "8 hours"),
        (24, "1 day"),
    ]

    private func binding(for kind: NotificationKind) -> Binding<Bool> {
        Binding(
            get: { settings.values.notifies(kind) },
            set: { settings.values.setNotifies(kind, $0) }
        )
    }

    private var permissionText: String {
        switch notifier.permission {
        case .notAsked: "Not asked yet"
        case .allowed: "Allowed"
        case .denied: "Denied: allow DevHub in System Settings → Notifications"
        }
    }
}

#Preview {
    ScrollView {
        NotificationsSection()
            .padding()
    }
    .previewEnvironment()
}
