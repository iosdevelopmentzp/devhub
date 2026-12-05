import SwiftUI
import DevHubDomain
import DevHubUI

struct ProjectDependencyRow: View {
    @Environment(Toaster.self) private var toaster
    @Environment(AppActions.self) private var appActions

    let model: ProjectDependencyRowModel
    let onToggle: () -> Void
    let onSelect: () -> Void

    private static var chevronSide: CGFloat { 16 }

    var body: some View {
        RowContainer(verticalPadding: 7, isHighlighted: model.isSelected) { isHovered in
            HStack(alignment: .top, spacing: Space.s) {
                chevron
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: Space.s - 2) {
                        Text(model.name)
                            .font(Typo.rowTitle)
                            .lineLimit(1)
                            .truncationMode(.middle)
                            .hintWhenTruncated(model.name)
                        Text(model.version)
                            .font(Typo.mono)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .fixedSize()
                        StatusBadge(model: model.relation)
                        if let attention = model.attention {
                            ModelTag(model: attention)
                        }
                        if let alsoUnder = model.alsoUnder {
                            ModelTag(model: alsoUnder, isPlain: true)
                        }
                    }
                    Text(secondLine)
                        .font(Typo.meta)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .hint(model.sourceHint)
                }
                Spacer(minLength: Space.xs)
                HoverActions(isVisible: isHovered, count: 3, spacing: 2) {
                    IconButton(systemImage: "doc.on.doc", help: "Copy name and version") { copyNameAndVersion() }
                    if model.repositoryURL != nil {
                        IconButton(systemImage: "safari", help: "Open the repository in the browser") { openRepository() }
                    }
                    if model.finderPath != nil {
                        IconButton(systemImage: "folder", help: "Show the package in Finder") { showInFinder() }
                    }
                }
            }
            .padding(.leading, CGFloat(model.depth) * Space.l)
            .contentShape(Rectangle())
            .onTapGesture(perform: onSelect)
        }
        .contextMenu { menu }
    }

    private var secondLine: String {
        [model.source, model.usedBy].compactMap { $0 }.joined(separator: " · ")
    }

    @ViewBuilder
    private var chevron: some View {
        if model.isExpandable {
            Button(action: onToggle) {
                Image(systemName: model.isExpanded ? "chevron.down" : "chevron.right")
                    .font(Typo.micro)
                    .foregroundStyle(.secondary)
                    .frame(width: Self.chevronSide, height: Self.chevronSide)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .hint(model.isExpanded ? "Hide the packages it needs" : "Show the packages it needs")
        } else {
            Color.clear
                .frame(width: Self.chevronSide, height: Self.chevronSide)
        }
    }

    @ViewBuilder
    private var menu: some View {
        Button("Copy Name and Version", systemImage: "doc.on.doc") { copyNameAndVersion() }
        if let address = model.address {
            Button("Copy Address", systemImage: "link") { toaster.copy(address, label: "Address") }
        }
        if model.repositoryURL != nil {
            Button("Open Repository", systemImage: "safari") { openRepository() }
        }
        if model.finderPath != nil {
            Button("Show in Finder", systemImage: "folder") { showInFinder() }
        }
    }

    private func copyNameAndVersion() {
        toaster.copy(model.nameAndVersion, label: "Name and version")
    }

    private func openRepository() {
        appActions.open(model.repositoryURL)
    }

    private func showInFinder() {
        guard let path = model.finderPath else { return }
        appActions.revealInFinder(path: path)
    }
}

#Preview {
    ProjectDependencyRow(model: .preview, onToggle: {}, onSelect: {})
        .frame(width: 640)
        .previewEnvironment()
}
