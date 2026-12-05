import SwiftUI

package struct RowContainer<Content: View>: View {
    private let verticalPadding: CGFloat
    private let isHighlighted: Bool
    private let highlight: Color
    private let content: (_ isHovered: Bool) -> Content

    @State private var isHovered = false

    private static var highlightInsets: EdgeInsets { EdgeInsets(top: 1, leading: 6, bottom: 1, trailing: 6) }

    package init(
        verticalPadding: CGFloat = 8,
        isHighlighted: Bool = false,
        highlight: Color = Color.accentColor.opacity(0.08),
        @ViewBuilder content: @escaping (_ isHovered: Bool) -> Content
    ) {
        self.verticalPadding = verticalPadding
        self.isHighlighted = isHighlighted
        self.highlight = highlight
        self.content = content
    }

    package var body: some View {
        content(isHovered)
            .padding(.horizontal, Space.gutter)
            .padding(.vertical, verticalPadding)
            .background {
                if let fill {
                    RoundedRectangle(cornerRadius: Radius.row, style: .continuous)
                        .fill(fill)
                        .padding(Self.highlightInsets)
                }
            }
            .contentShape(Rectangle())
            .onHover { isHovered = $0 }
    }

    private var fill: Color? {
        if isHighlighted { return highlight }
        return isHovered ? Theme.hover : nil
    }
}

#Preview {
    VStack(spacing: 0) {
        RowContainer { isHovered in
            HStack {
                Text("Hover this row")
                Spacer()
                IconButton(systemImage: "trash", help: "Delete", tint: .red) {}
                    .opacity(isHovered ? 1 : 0)
            }
        }
        Divider()
        RowContainer(verticalPadding: 7, isHighlighted: true) { _ in
            Text("Highlighted row")
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
    .frame(width: 400)
    .background(Theme.surface)
}
