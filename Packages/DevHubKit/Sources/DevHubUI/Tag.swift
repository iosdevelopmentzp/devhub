import SwiftUI

package struct Tag: View {
    private let text: String
    private let tint: Color
    private let systemImage: String?

    private static let padding = EdgeInsets(top: 3, leading: 7, bottom: 3, trailing: 7)
    private static let iconPadding = EdgeInsets(top: 3, leading: 4, bottom: 3, trailing: 4)

    package init(_ text: String, tint: Color = .secondary, systemImage: String? = nil) {
        self.text = text
        self.tint = tint
        self.systemImage = systemImage
    }

    package var body: some View {
        HStack(spacing: 3) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(Typo.micro)
            }
            if text.isEmpty == false {
                Text(text)
                    .lineLimit(1)
            }
        }
        .font(Typo.meta.weight(.medium))
        .padding(text.isEmpty ? Self.iconPadding : Self.padding)
        .foregroundStyle(tint)
        .background(tint.opacity(0.14), in: Capsule())
        .fixedSize()
    }
}

#Preview {
    HStack(spacing: Space.s) {
        Tag("clean", tint: .green, systemImage: "checkmark")
        Tag("3 changed", tint: .orange, systemImage: "pencil")
        Tag("main", tint: .indigo)
        Tag("", tint: .red, systemImage: "exclamationmark.triangle.fill")
    }
    .padding()
}
