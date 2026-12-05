#if DEBUG
import SwiftUI
import DevHubDomain
import DevHubUI

struct AILaunchDebugOverlay: View {
    @Environment(AILaunchStore.self) private var launcher

    var body: some View {
        if let request = launcher.debugCard {
            ZStack {
                Theme.shadow
                AILaunchCard(request: request, onClose: launcher.closeDebugCard)
                    .background(Theme.surface, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: Radius.card, style: .continuous).stroke(Theme.border))
                    .shadow(color: Theme.shadow, radius: Space.m, y: Space.xs)
            }
        }
    }
}

#Preview {
    AILaunchDebugOverlay()
        .frame(width: 720, height: 820)
        .previewEnvironment()
}
#endif
