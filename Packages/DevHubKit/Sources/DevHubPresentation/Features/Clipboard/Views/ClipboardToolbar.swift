import SwiftUI
import DevHubDomain
import DevHubUI

struct ClipboardToolbar: View {
    @Binding var kind: ClipboardKindFilter
    let countText: String
    let isRecording: Bool
    let canClear: Bool
    let settings: ClipboardSettings
    let runningApps: [ClipboardSourceApp]
    let onToggleRecording: () -> Void
    let onClear: () -> Void
    let onKeepDays: (Int) -> Void
    let onMemoryOnly: (Bool) -> Void
    let onIgnore: (ClipboardSourceApp) -> Void
    let onStopIgnoring: (String) -> Void

    var body: some View {
        ScreenToolbar {
            HStack(spacing: Space.s) {
                Text(countText)
                    .font(Typo.meta)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .fixedSize()
                Button(action: onToggleRecording) {
                    StatusBadge(model: ClipboardText.status(isRecording: isRecording), isLive: isRecording)
                }
                .buttonStyle(.plain)
            }
        } trailing: {
            TabSearchField()
            ClipboardSettingsMenu(
                settings: settings,
                runningApps: runningApps,
                onKeepDays: onKeepDays,
                onMemoryOnly: onMemoryOnly,
                onIgnore: onIgnore,
                onStopIgnoring: onStopIgnoring
            )
        } actions: {
            SegmentedTabs(
                selection: $kind,
                items: ClipboardKindFilter.allCases.map { SegmentedTabItem(id: $0, title: $0.title) },
                style: .track
            )
            Spacer(minLength: Space.s)
            Button("Clear…", action: onClear)
                .disabled(canClear == false)
                .fixedSize()
                .hint("Remove the items that are not pinned")
        }
    }
}

#Preview {
    @Previewable @State var kind = ClipboardKindFilter.all
    ClipboardToolbar(
        kind: $kind,
        countText: "4 items",
        isRecording: true,
        canClear: true,
        settings: .initial,
        runningApps: [],
        onToggleRecording: {},
        onClear: {},
        onKeepDays: { _ in },
        onMemoryOnly: { _ in },
        onIgnore: { _ in },
        onStopIgnoring: { _ in }
    )
    .frame(width: 640)
    .previewEnvironment()
}
