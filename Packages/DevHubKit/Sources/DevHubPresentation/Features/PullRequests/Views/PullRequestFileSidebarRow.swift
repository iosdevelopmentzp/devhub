import SwiftUI
import DevHubUI

struct PullRequestFileSidebarRow: View, Equatable {
    @Environment(Toaster.self) private var toaster

    let model: PullRequestFileSidebarRowModel
    let isSelected: Bool
    let actions: PullRequestDetailActions
    let onSelect: () -> Void

    static func == (lhs: PullRequestFileSidebarRow, rhs: PullRequestFileSidebarRow) -> Bool {
        lhs.model == rhs.model && lhs.isSelected == rhs.isSelected && lhs.actions.request == rhs.actions.request
    }

    var body: some View {
        RowContainer(verticalPadding: Space.xs + 1, isHighlighted: isSelected) { _ in
            HStack(alignment: .top, spacing: Space.s) {
                Text(model.letter)
                    .font(Typo.mono.weight(.bold))
                    .foregroundStyle(model.isViewed ? Color.secondary : model.letterTint.color)
                    .frame(width: Space.gutter)
                    .padding(.top, 1)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: Space.xs) {
                        Text(model.fileName)
                            .font(Typo.rowTitle)
                            .foregroundStyle(model.isViewed ? .secondary : .primary)
                            .lineLimit(1)
                            .truncationMode(.middle)
                        if model.isChanged {
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .font(Typo.micro)
                                .foregroundStyle(.orange)
                                .hint("Changed since your review")
                        }
                        if let threadCountText = model.threadCountText {
                            Label(threadCountText, systemImage: "bubble.left")
                                .font(Typo.meta)
                                .foregroundStyle(.orange)
                                .fixedSize()
                                .hint("Open threads on this file")
                        }
                    }
                    HStack(spacing: Space.s - 2) {
                        Text(model.folder)
                            .font(Typo.mono)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .truncationMode(.head)
                        Spacer(minLength: 2)
                        Text(model.additionsText)
                            .font(Typo.mono)
                            .foregroundStyle(.green)
                        Text(model.deletionsText)
                            .font(Typo.mono)
                            .foregroundStyle(.red)
                    }
                }
                Image(systemName: model.isViewed ? "checkmark.circle.fill" : "circle")
                    .font(Typo.label)
                    .foregroundStyle(model.isViewed ? Color.green : Color.secondary.opacity(0.5))
                    .padding(.top, 2)
                    .hint(model.isViewed ? "Viewed. Click to clear the mark." : "Not viewed yet. Click to mark the file as viewed.")
                    .onTapGesture { actions.toggleViewed(model.id) }
            }
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: onSelect)
        .hint(model.hint)
        .contextMenu {
            Button("Show Diff", systemImage: "text.alignleft", action: onSelect)
            Button(model.isViewed ? "Clear Viewed" : "Mark as Viewed", systemImage: "checkmark.circle") { actions.toggleViewed(model.id) }
            Divider()
            Button("Open in Editor", systemImage: "arrow.up.forward.app") { actions.openFile(model.path, nil) }
            Button("Open in Browser", systemImage: "safari") { actions.openFileOnWeb(model.path, nil) }
            Divider()
            Button("Copy Path", systemImage: "doc.on.doc") { toaster.copy(model.path) }
            Button("Copy File Name", systemImage: "doc.on.doc") { toaster.copy(model.fileName) }
        }
    }
}

#Preview {
    VStack(spacing: 0) {
        PullRequestFileSidebarRow(model: .preview, isSelected: true, actions: .preview, onSelect: {})
        PullRequestFileSidebarRow(model: PullRequestFileSidebarModel.preview.rows[1], isSelected: false, actions: .preview, onSelect: {})
    }
    .previewEnvironment()
    .frame(width: 280)
}
