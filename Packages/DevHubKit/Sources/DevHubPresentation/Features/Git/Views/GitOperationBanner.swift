import SwiftUI
import DevHubDomain
import DevHubUI

struct GitOperationBanner: View {
    let text: String
    let canContinue: Bool
    let launch: AILaunchRequest?
    let onTerminal: () -> Void
    let onContinue: () -> Void
    let onAbort: () -> Void

    var body: some View {
        HStack(spacing: Space.s) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(Tint.orange.color)
            Text(text)
                .font(Typo.meta)
                .lineLimit(2)
                .frame(maxWidth: .infinity, alignment: .leading)
            if let launch {
                AILaunchPoint(request: launch)
            }
            Button("Terminal", action: onTerminal)
                .fixedSize()
            if canContinue {
                Button("Continue", action: onContinue)
                    .fixedSize()
            }
            Button("Abort", role: .destructive, action: onAbort)
                .fixedSize()
        }
        .controlSize(.small)
        .padding(Space.s)
        .background(Tint.orange.color.opacity(0.1), in: RoundedRectangle(cornerRadius: Radius.row, style: .continuous))
    }
}

#Preview {
    GitOperationBanner(
        text: "Rebase in progress. Resolve conflicts in the terminal or Xcode, then continue.",
        canContinue: true,
        launch: nil,
        onTerminal: {},
        onContinue: {},
        onAbort: {}
    )
    .padding(Space.gutter)
    .frame(width: 640)
    .previewEnvironment()
}
