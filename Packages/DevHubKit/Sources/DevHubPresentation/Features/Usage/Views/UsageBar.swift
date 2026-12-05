import SwiftUI
import DevHubDomain
import DevHubUI

struct UsageBar: View {
    let model: UsageMeterModel

    private static let height: CGFloat = 4

    var body: some View {
        Capsule()
            .fill(Theme.divider)
            .frame(height: Self.height)
            .overlay(alignment: .leading) {
                GeometryReader { proxy in
                    Capsule()
                        .fill(model.levelTint?.color ?? .accentColor)
                        .frame(width: max(Self.height, proxy.size.width * min(max(model.fraction, 0), 1)))
                }
            }
    }
}

#Preview {
    UsageBar(model: .preview)
        .frame(width: 160)
        .padding()
}
