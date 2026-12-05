import SwiftUI

package struct SectionCard<Trailing: View, Content: View>: View {
    private let title: String
    private let systemImage: String?
    private let count: String?
    private let isExpanded: Binding<Bool>?
    private let trailing: Trailing
    private let content: Content

    package init(
        _ title: String,
        systemImage: String?,
        count: String?,
        isExpanded: Binding<Bool>?,
        @ViewBuilder trailing: () -> Trailing,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.systemImage = systemImage
        self.count = count
        self.isExpanded = isExpanded
        self.trailing = trailing()
        self.content = content()
    }

    package var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            if isOpen {
                content
                    .padding(.top, Space.m)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(Space.m)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(CardBackground())
    }

    private var isOpen: Bool {
        isExpanded?.wrappedValue ?? true
    }

    private var header: some View {
        HStack(spacing: Space.s) {
            if isExpanded != nil {
                Button(action: toggle) {
                    titleLabel
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            } else {
                titleLabel
            }
            Spacer(minLength: Space.s)
            trailing
            if isExpanded != nil {
                IconButton(systemImage: isOpen ? "chevron.up" : "chevron.down", help: isOpen ? "Hide \(title)" : "Show \(title)", tint: .secondary, action: toggle)
            }
        }
    }

    private var titleLabel: some View {
        HStack(spacing: Space.s) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(Typo.body.weight(.medium))
                    .foregroundStyle(.secondary)
            }
            Text(title)
                .font(Typo.title)
                .lineLimit(1)
            if let count {
                CountBadge(count)
            }
        }
    }

    private func toggle() {
        guard let isExpanded else { return }
        withAnimation(Motion.fold) {
            isExpanded.wrappedValue.toggle()
        }
    }
}

package extension SectionCard where Trailing == EmptyView {

    init(_ title: String, systemImage: String?, count: String?, isExpanded: Binding<Bool>?, @ViewBuilder content: () -> Content) {
        self.init(title, systemImage: systemImage, count: count, isExpanded: isExpanded) {
            EmptyView()
        } content: {
            content()
        }
    }

    init(_ title: String, systemImage: String?, @ViewBuilder content: () -> Content) {
        self.init(title, systemImage: systemImage, count: nil, isExpanded: nil, content: content)
    }
}

#Preview {
    @Previewable @State var isExpanded = true
    VStack(spacing: Space.m) {
        SectionCard("Description", systemImage: "text.alignleft") {
            Text("Adds the sign in screen.")
                .font(Typo.body)
        }
        SectionCard("Checks", systemImage: "checklist", count: "12", isExpanded: $isExpanded) {
            Button("Re-run") {}
                .controlSize(.small)
        } content: {
            Text("All checks passed.")
                .font(Typo.body)
        }
    }
    .padding()
    .frame(width: 520)
    .background(Theme.base)
}
