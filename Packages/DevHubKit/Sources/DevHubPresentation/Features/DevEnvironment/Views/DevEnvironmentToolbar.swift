import SwiftUI
import DevHubDomain
import DevHubUI

struct DevEnvironmentToolbar: View {
    let readAt: Date?
    let isReading: Bool
    let onRefresh: () -> Void

    var body: some View {
        ScreenToolbar {
            TimelineView(.periodic(from: .now, by: 60)) { _ in
                Text(DevEnvironmentText.readAge(readAt, isReading: isReading))
                    .font(Typo.meta)
                    .foregroundStyle(.secondary)
                    .fixedSize()
            }
        } trailing: {
            TabSearchField()
            IconButton(systemImage: "arrow.clockwise", help: "Read everything again", action: onRefresh)
                .disabled(isReading)
        }
    }
}

#Preview {
    DevEnvironmentToolbar(readAt: .now.addingTimeInterval(-300), isReading: false, onRefresh: {})
        .frame(width: 640)
        .previewEnvironment()
}
