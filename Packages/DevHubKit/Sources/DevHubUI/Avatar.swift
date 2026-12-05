import SwiftUI

package struct Avatar: View {
    private let name: String
    private let size: CGFloat

    package init(name: String, size: CGFloat = 24) {
        self.name = name
        self.size = size
    }

    package var body: some View {
        Text(AvatarAppearance.initials(for: name))
            .font(.system(size: size * 0.42, weight: .semibold))
            .foregroundStyle(tint)
            .frame(width: size, height: size)
            .background(tint.opacity(0.16), in: Circle())
            .accessibilityLabel(name)
    }

    private var tint: Color {
        AvatarAppearance.tint(for: name).color
    }
}

#Preview {
    HStack {
        Avatar(name: "alex")
        Avatar(name: "sam")
        Avatar(name: "Lee Park", size: 32)
        Avatar(name: "github-actions[bot]", size: 20)
        Avatar(name: "")
    }
    .padding()
}
