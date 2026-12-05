import SwiftUI
import DevHubDomain
import DevHubUI

struct VideoEngineCard: View {
    let model: VideoEngineModel
    let onInstall: () -> Void
    let onGetHomebrew: () -> Void
    let onCheckAgain: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: Space.s + 2) {
            icon
            VStack(alignment: .leading, spacing: Space.xs) {
                Text(model.title)
                    .font(Typo.rowTitle)
                if model.detail.isEmpty == false {
                    Text(model.detail)
                        .font(Typo.meta)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if let command = model.command {
                    Text(command)
                        .font(Typo.mono)
                        .copyOnClick(command, label: "command")
                }
            }
            Spacer(minLength: Space.s)
            actions
        }
        .padding(Space.m)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                .fill(model.tint.color.opacity(0.08))
        )
    }

    @ViewBuilder
    private var icon: some View {
        if model.isWorking {
            ProgressView()
                .controlSize(.small)
        } else {
            Image(systemName: model.icon)
                .font(Typo.rowTitle)
                .foregroundStyle(model.tint.color)
        }
    }

    @ViewBuilder
    private var actions: some View {
        switch model.action {
        case .install(let title):
            Button(title, systemImage: "arrow.down.circle", action: onInstall)
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
                .fixedSize()
                .hint("Runs brew install ffmpeg. Every line shows in the Output panel.")
        case .getHomebrew:
            HStack(spacing: Space.s - 2) {
                Button("Get Homebrew", systemImage: "safari", action: onGetHomebrew)
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                    .fixedSize()
                    .hint("Opens the Homebrew releases page on GitHub. Download the .pkg file and open it.")
                checkAgain
            }
        case .checkAgain:
            checkAgain
        case nil:
            EmptyView()
        }
    }

    private var checkAgain: some View {
        Button("Check Again", action: onCheckAgain)
            .controlSize(.small)
            .fixedSize()
            .hint("Looks for ffmpeg, ffprobe and libx264 again")
    }
}

#Preview {
    VideoEngineCard(model: .preview, onInstall: {}, onGetHomebrew: {}, onCheckAgain: {})
        .padding()
        .previewEnvironment()
}
