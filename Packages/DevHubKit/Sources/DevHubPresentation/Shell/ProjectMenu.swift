import SwiftUI
import DevHubDomain
import DevHubUI

struct ProjectMenu: View {
    @Environment(ProjectSession.self) private var session

    @State private var isHovered = false

    private static let maximumWidth: CGFloat = 200

    var body: some View {
        Menu {
            ForEach(switchItems) { item in
                Button {
                    session.selectedProjectID = item.id
                } label: {
                    if item.isSelected {
                        Label(item.title, systemImage: "checkmark")
                    } else {
                        Text(item.title)
                    }
                }
                .modifier(ProjectShortcutModifier(digit: item.digit))
            }
            Divider()
            Button("Add Project…", systemImage: "plus") {
                guard let folder = FolderPicker.chooseFolder(
                    directory: ProjectPath("~/Documents/Projects").url,
                    prompt: "Add Project",
                    message: "Choose the folder of an iOS project: the git checkout with the .xcodeproj or .xcworkspace"
                ) else { return }
                session.addProject(at: folder)
            }
        } label: {
            HStack(spacing: Space.xs) {
                Text(session.selectedProject.name)
                    .font(Typo.rowTitle)
                    .lineLimit(1)
                    .hintWhenTruncated(session.selectedProject.name)
                Image(systemName: "chevron.up.chevron.down")
                    .font(Typo.micro)
                    .foregroundStyle(.secondary)
            }
            .padding(Space.xs)
            .background(isHovered ? Theme.hover : .clear, in: RoundedRectangle(cornerRadius: Radius.row, style: .continuous))
            .contentShape(Rectangle())
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .onHover { isHovered = $0 }
        .frame(maxWidth: Self.maximumWidth, alignment: .leading)
        .fixedSize(horizontal: true, vertical: false)
        .background(ProjectShortcuts(items: switchItems) { session.selectedProjectID = $0 })
    }

    private var switchItems: [ProjectSwitchItem] {
        ProjectSwitchMapper.items(projects: session.projects, selectedID: session.selectedProjectID)
    }
}
