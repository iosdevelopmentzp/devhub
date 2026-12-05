import SwiftUI
import DevHubDomain
import DevHubUI

struct HeaderView: View {
    @Environment(Navigator.self) private var navigator
    @Environment(ProjectSession.self) private var session
    @Environment(AppActions.self) private var appActions
    @Environment(ActivityLog.self) private var activity
    @Environment(InboxStore.self) private var inbox
    @Environment(\.isPinnedWindow) private var isPinnedWindow
    @Environment(\.togglePin) private var togglePin

    static let paletteHint = "Search or run (⌘K): tabs, actions, branches, simulators, worktrees, requests, sessions. Type > and a command to run it in the command line"

    var body: some View {
        HStack(spacing: Space.s) {
            ProjectMenu()
            if session.hasProject {
                Image(systemName: "chevron.compact.right")
                    .font(Typo.meta)
                    .foregroundStyle(.tertiary)
                ContextChip()
                    .layoutPriority(2)
            }
            Spacer(minLength: 0)
            commandSlot
                .layoutPriority(1)
            Spacer(minLength: 0)
            UsageChip()
            HStack(spacing: Space.xs / 2) {
                bellButton
                pinButton
                settingsButton
            }
        }
        .padding(.horizontal, Space.gutter)
        .padding(.vertical, Space.s)
        .background(PanelDragArea())
        .background(paletteShortcut)
    }

    private var badgeCount: Int {
        activity.unreadCount + inbox.unreadCount
    }

    private var commandSlot: some View {
        ViewThatFits(in: .horizontal) {
            CommandField(prompt: "Search or run…", shortcut: "⌘K") {
                navigator.togglePalette()
            }
            .hint(Self.paletteHint)
            IconButton(systemImage: "magnifyingglass", help: Self.paletteHint) {
                navigator.togglePalette()
            }
        }
    }

    private var paletteShortcut: some View {
        Button("") {
            navigator.togglePalette()
        }
        .keyboardShortcut("k", modifiers: .command)
        .opacity(0)
        .allowsHitTesting(false)
    }

    private var bellButton: some View {
        IconButton(
            systemImage: badgeCount > 0 ? "bell.badge" : "bell",
            help: "Notifications: the events of the last 30 days and the Inbox",
            tint: navigator.selection == .feature(.notifications) ? .accentColor : .primary
        ) {
            appActions.openNotifications()
        }
        .overlay(alignment: .topTrailing) {
            if badgeCount > 0 {
                Text(badgeCount > 99 ? "99+" : "\(badgeCount)")
                    .font(Typo.micro)
                    .monospacedDigit()
                    .padding(.horizontal, Space.xs)
                    .background(Color.accentColor, in: Capsule())
                    .foregroundStyle(Color.white)
                    .fixedSize()
                    .alignmentGuide(.top) { $0[VerticalAlignment.center] }
                    .alignmentGuide(.trailing) { $0[HorizontalAlignment.center] }
                    .allowsHitTesting(false)
            }
        }
    }

    private var pinButton: some View {
        IconButton(
            systemImage: isPinnedWindow ? "pin.fill" : "pin",
            help: isPinnedWindow ? "Unpin: go back to the menu bar panel" : "Pin: keep DevHub open as a normal window with a Dock icon",
            tint: isPinnedWindow ? .accentColor : .primary
        ) {
            togglePin()
        }
    }

    private var settingsButton: some View {
        IconButton(
            systemImage: "gearshape",
            help: "Settings",
            tint: navigator.selection == .feature(.settings) ? .accentColor : .primary
        ) {
            appActions.openSettings()
        }
    }
}

#Preview {
    HeaderView()
        .previewEnvironment()
}
