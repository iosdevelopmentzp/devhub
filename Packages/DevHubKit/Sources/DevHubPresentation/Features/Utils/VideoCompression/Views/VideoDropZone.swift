import SwiftUI
import DevHubDomain
import DevHubUI

struct VideoDropZone: View {
    let isTargeted: Bool
    let isCompact: Bool
    let onChoose: () -> Void

    private static let iconSize: CGFloat = 34
    private static let textWidth: CGFloat = 400

    var body: some View {
        content
            .frame(maxWidth: .infinity, maxHeight: isCompact ? nil : .infinity)
            .background(
                RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                    .fill(isTargeted ? Color.accentColor.opacity(0.08) : Theme.base)
            )
            .overlay(
                RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                    .strokeBorder(isTargeted ? Color.accentColor : Theme.border, style: StrokeStyle(lineWidth: isTargeted ? 2 : 1, dash: [6, 4]))
            )
    }

    @ViewBuilder
    private var content: some View {
        if isCompact {
            HStack(spacing: Space.s) {
                Image(systemName: "arrow.down.doc")
                    .foregroundStyle(isTargeted ? Color.accentColor : .secondary)
                Text("Drop more videos here, or")
                    .foregroundStyle(.secondary)
                Button("Choose Videos…", action: onChoose)
                    .buttonStyle(LinkButtonStyle(.accent, weight: .medium))
                Spacer(minLength: 0)
            }
            .font(Typo.body)
            .padding(.horizontal, Space.m)
            .padding(.vertical, Space.s + 2)
            .hint("You can also drop videos on the DevHub icon in the menu bar while the panel is closed.")
        } else {
            VStack(spacing: Space.s + 2) {
                Image(systemName: "film.stack")
                    .font(.system(size: Self.iconSize))
                    .foregroundStyle(isTargeted ? Color.accentColor : .secondary)
                Text(isTargeted ? "Drop to compress" : "Drop videos here")
                    .font(Typo.title)
                Text("DevHub compresses each video with ffmpeg and saves it next to the original as “<name> compressed.mp4”. The original stays.")
                    .font(Typo.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: Self.textWidth)
                Button("Choose Videos…", action: onChoose)
                    .fixedSize()
                Label("Panel closed? Drop videos on the DevHub icon in the menu bar.", systemImage: "menubar.arrow.up.rectangle")
                    .font(Typo.meta)
                    .foregroundStyle(.secondary)
                    .padding(.top, Space.xs)
            }
            .padding(Space.xl)
        }
    }
}

#Preview {
    VideoDropZone(isTargeted: false, isCompact: false, onChoose: {})
        .frame(height: 320)
        .padding()
}
