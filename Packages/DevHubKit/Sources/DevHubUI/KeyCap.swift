import SwiftUI

package struct KeyCap: View {
    private let text: String

    private static let padding = EdgeInsets(top: 1, leading: 5, bottom: 1, trailing: 5)
    private static let cornerRadius: CGFloat = 4

    package init(_ text: String) {
        self.text = text
    }

    package var body: some View {
        Text(text)
            .font(Typo.micro)
            .foregroundStyle(.secondary)
            .lineLimit(1)
            .padding(Self.padding)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: Self.cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Self.cornerRadius, style: .continuous)
                    .strokeBorder(Theme.border)
            )
            .fixedSize()
    }
}

#Preview {
    HStack {
        KeyCap("⌘K")
        KeyCap("⌘F")
        KeyCap("esc")
    }
    .padding()
    .background(Theme.base)
}
