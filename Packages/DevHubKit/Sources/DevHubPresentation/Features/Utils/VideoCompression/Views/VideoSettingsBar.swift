import SwiftUI
import DevHubDomain
import DevHubUI

struct VideoSettingsBar: View {
    @Binding var settings: VideoCompressionSettings
    let engine: VideoEngineModel

    var body: some View {
        ScreenToolbar {
            Text("Quality")
                .font(Typo.label.weight(.semibold))
                .foregroundStyle(.secondary)
                .fixedSize()
            SegmentedTabs(
                selection: $settings.quality,
                items: VideoQuality.allCases.map { SegmentedTabItem(id: $0, title: VideoCompressionText.title(for: $0)) },
                style: .track
            )
            Toggle("Keep sound", isOn: $settings.keepsAudio)
                .toggleStyle(.checkbox)
                .font(Typo.label)
                .fixedSize()
                .hint("Off: the result has no audio track")
        } trailing: {
            if engine.showsChip {
                StatusBadge(model: engine.chipTag, isLive: engine.isWorking)
            }
        }
    }
}

#Preview {
    VideoSettingsBar(settings: .constant(.standard), engine: VideoEngineMapper.model(for: .ready(version: "9.0.2", path: "/opt/homebrew/bin/ffmpeg"), install: .idle, isChecking: false))
        .frame(width: 640)
        .previewEnvironment()
}
