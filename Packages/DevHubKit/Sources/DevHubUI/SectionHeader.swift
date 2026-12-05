import SwiftUI

package struct SectionHeader<Trailing: View>: View {
    private let title: String
    private let count: String?
    private let trailing: Trailing

    package init(_ title: String, count: String?, @ViewBuilder trailing: () -> Trailing) {
        self.title = title
        self.count = count
        self.trailing = trailing()
    }

    package init(_ title: String, @ViewBuilder trailing: () -> Trailing) {
        self.init(title, count: nil, trailing: trailing)
    }

    package var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s - 2) {
            Text(title)
                .font(Typo.label.weight(.semibold))
                .foregroundStyle(.secondary)
                .lineLimit(1)
            if let count {
                CountBadge(count)
            }
            Spacer(minLength: Space.s)
            trailing
        }
    }
}

package extension SectionHeader where Trailing == EmptyView {

    init(_ title: String) {
        self.init(title, count: nil) { EmptyView() }
    }

    init(_ title: String, count: String?) {
        self.init(title, count: count) { EmptyView() }
    }
}

#Preview {
    VStack(alignment: .leading, spacing: Space.m) {
        SectionHeader("Recent")
        SectionHeader("Today", count: "4")
        SectionHeader("Quick actions", count: "8") {
            Button("Edit") {}
                .buttonStyle(LinkButtonStyle(.accent))
        }
    }
    .padding()
    .frame(width: 420)
    .background(Theme.base)
}
