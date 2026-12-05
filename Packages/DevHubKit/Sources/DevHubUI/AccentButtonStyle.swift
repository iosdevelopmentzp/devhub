import SwiftUI

package struct AccentButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.controlSize) private var controlSize

    package init() {}

    package func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(font.weight(.semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, horizontalPadding)
            .frame(minHeight: height)
            .background(
                Color.accentColor.opacity(fillOpacity(isPressed: configuration.isPressed)),
                in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous)
            )
            .contentShape(RoundedRectangle(cornerRadius: Radius.control, style: .continuous))
    }

    private var font: Font {
        switch controlSize {
        case .mini, .small: Typo.meta
        case .regular, .large, .extraLarge: Typo.body
        @unknown default: Typo.body
        }
    }

    private var height: CGFloat {
        switch controlSize {
        case .mini, .small: 22
        case .regular: 26
        case .large, .extraLarge: 32
        @unknown default: 26
        }
    }

    private var horizontalPadding: CGFloat {
        switch controlSize {
        case .mini, .small: Space.s
        case .regular: Space.m - 2
        case .large, .extraLarge: Space.m
        @unknown default: Space.m - 2
        }
    }

    private func fillOpacity(isPressed: Bool) -> Double {
        guard isEnabled else { return 0.4 }
        return isPressed ? 0.8 : 1
    }
}

#Preview {
    HStack(spacing: Space.gutter) {
        Button("Approve", systemImage: "checkmark.seal") {}
            .buttonStyle(AccentButtonStyle())
        Button("Merge…", systemImage: "arrow.triangle.merge") {}
            .buttonStyle(AccentButtonStyle())
            .disabled(true)
        Button("Build & Run", systemImage: "play.fill") {}
            .buttonStyle(AccentButtonStyle())
            .controlSize(.large)
        Button("Commit", systemImage: "checkmark") {}
            .buttonStyle(AccentButtonStyle())
            .controlSize(.small)
    }
    .padding(Space.gutter)
}
