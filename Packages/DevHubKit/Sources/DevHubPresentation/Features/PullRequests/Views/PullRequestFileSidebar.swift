import SwiftUI
import DevHubUI

struct PullRequestFileSidebar: View {
    let model: PullRequestFileSidebarModel?
    let selectedID: String?
    let actions: PullRequestDetailActions
    let onSelect: (String) -> Void

    @State private var query = ""
    @FocusState private var isSearchFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let model = model.map({ PullRequestFileSidebarMapper.filtered($0, query: query) }) {
                header(model)
                Divider()
                list(model)
            } else {
                ProgressView()
                    .controlSize(.small)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(Theme.base)
    }

    private func header(_ model: PullRequestFileSidebarModel) -> some View {
        VStack(alignment: .leading, spacing: Space.s) {
            HStack(spacing: Space.s - 2) {
                Text(model.title)
                    .font(Typo.label.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer(minLength: Space.xs)
                IconButton(systemImage: "chevron.up", help: "Show the diff of the previous file") { step(-1, in: model) }
                    .disabled(neighbour(-1, in: model) == nil)
                IconButton(systemImage: "chevron.down", help: "Show the diff of the next file") { step(1, in: model) }
                    .disabled(neighbour(1, in: model) == nil)
            }
            VStack(alignment: .leading, spacing: Space.xs - 1) {
                Text(model.progressText)
                    .font(Typo.meta)
                    .foregroundStyle(.secondary)
                ProgressView(value: model.progress)
                    .controlSize(.small)
                    .tint(.green)
            }
            .hint("Files marked as viewed with the box of a file or the circle of a row")
            SearchField(prompt: "Filter files", text: $query, focus: $isSearchFocused)
            if model.groups.isEmpty == false {
                FlowLayout(spacing: Space.s - 2) {
                    ForEach(model.groups) { group in
                        Button {
                            actions.toggleFileGroup(group.id)
                        } label: {
                            Tag(group.title, tint: group.tint.color, systemImage: group.icon)
                                .opacity(group.isHidden ? 0.75 : 1)
                        }
                        .buttonStyle(.plain)
                        .hint(group.hint)
                    }
                }
            }
        }
        .padding(.horizontal, Space.gutter)
        .padding(.vertical, Space.s + 2)
    }

    @ViewBuilder
    private func list(_ model: PullRequestFileSidebarModel) -> some View {
        if let emptyText = model.emptyText {
            Text(emptyText)
                .font(Typo.meta)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(Space.gutter)
        } else {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(model.rows) { row in
                        PullRequestFileSidebarRow(model: row, isSelected: row.id == selectedID, actions: actions) {
                            onSelect(row.id)
                        }
                        .equatable()
                    }
                }
                .padding(.vertical, Space.xs)
            }
        }
    }

    private func neighbour(_ offset: Int, in model: PullRequestFileSidebarModel) -> String? {
        let ids = model.rows.map(\.id)
        guard ids.isEmpty == false else { return nil }
        guard let selectedID, let index = ids.firstIndex(of: selectedID) else { return offset > 0 ? ids.first : nil }
        let next = index + offset
        guard ids.indices.contains(next) else { return nil }
        return ids[next]
    }

    private func step(_ offset: Int, in model: PullRequestFileSidebarModel) {
        guard let id = neighbour(offset, in: model) else { return }
        onSelect(id)
    }
}

#Preview {
    PullRequestFileSidebar(model: .preview, selectedID: PullRequestFileSidebarRowModel.preview.id, actions: .preview, onSelect: { _ in })
        .previewEnvironment()
        .frame(width: 280, height: 400)
}
