import SwiftUI

package struct StatusBadge: View {
    private let text: String
    private let tint: Color
    private let systemImage: String?
    private let isLive: Bool
    private let hint: String?

    private static let padding = EdgeInsets(top: 3, leading: 7, bottom: 3, trailing: 7)

    package init(_ text: String, tint: Color, systemImage: String? = nil, isLive: Bool = false) {
        self.text = text
        self.tint = tint
        self.systemImage = systemImage
        self.isLive = isLive
        self.hint = nil
    }

    package init(model: TagModel, isLive: Bool = false) {
        self.text = model.text
        self.tint = model.tint.color
        self.systemImage = model.systemImage
        self.isLive = isLive
        self.hint = model.hint
    }

    package var body: some View {
        HStack(spacing: Space.xs) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(Typo.micro)
                    .symbolEffect(.pulse, isActive: isLive)
            } else if isLive {
                StatusDot(color: tint, isLive: true)
            }
            if text.isEmpty == false {
                Text(text)
                    .lineLimit(1)
            }
        }
        .font(Typo.meta.weight(.semibold))
        .foregroundStyle(tint)
        .padding(Self.padding)
        .background(tint.opacity(0.13), in: Capsule())
        .fixedSize()
        .hint(hint)
    }
}

#Preview {
    VStack(alignment: .leading, spacing: Space.s) {
        StatusBadge("Passed", tint: .green, systemImage: "checkmark.circle.fill")
        StatusBadge("Running", tint: .blue, systemImage: "arrow.triangle.2.circlepath", isLive: true)
        StatusBadge("Needs review", tint: .orange, systemImage: "eye")
        StatusBadge("Failed", tint: .red, systemImage: "xmark.octagon.fill")
        StatusBadge("Merged", tint: .purple, systemImage: "arrow.triangle.merge")
        StatusBadge("Building", tint: .blue, isLive: true)
        StatusBadge(model: TagModel("Draft", tint: .secondary, systemImage: "pencil", hint: "The request is a draft"))
    }
    .padding()
}
