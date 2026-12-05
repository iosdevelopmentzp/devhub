import SwiftUI

package struct CountBadge: View {
    private let text: String

    private static let padding = EdgeInsets(top: 1, leading: 6, bottom: 1, trailing: 6)

    package init(_ text: String) {
        self.text = text
    }

    package init(_ count: Int) {
        self.init("\(count)")
    }

    package var body: some View {
        Text(text)
            .font(Typo.micro)
            .monospacedDigit()
            .foregroundStyle(.secondary)
            .lineLimit(1)
            .padding(Self.padding)
            .background(Theme.divider, in: Capsule())
            .contentTransition(.numericText())
            .fixedSize()
    }
}

#Preview {
    HStack {
        CountBadge(3)
        CountBadge("128")
        CountBadge("3 devices")
    }
    .padding()
    .background(Theme.base)
}
