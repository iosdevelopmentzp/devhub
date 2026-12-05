import SwiftUI
import DevHubDomain
import DevHubUI

struct SettingsProjectsSection: View {
    @Environment(ProjectSession.self) private var session
    @Environment(ConfigStore.self) private var config
    @Environment(XcodeSelectionStore.self) private var xcodes
    @Environment(Toaster.self) private var toaster

    var body: some View {
        SettingsSection("Projects", footer: "Scheme and bundle ID are found in the project files. Change them here when the guess is wrong, or set them in .devhub/project.json.") {
            ForEach(session.projects) { project in
                ProjectSettingsRow(
                    model: ProjectSettingsRowMapper.model(
                        for: project,
                        isSelected: project.id == session.selectedProjectID,
                        hasLaunchIdentity: config.config.launch?.identity != nil,
                        projectCount: session.projects.count
                    ),
                    scheme: field(\.scheme, of: project),
                    bundleID: field(\.bundleID, of: project),
                    developerDir: xcodeChoice(of: project),
                    xcodeOptions: XcodeOptionMapper.options(
                        installations: xcodes.installations,
                        systemDeveloperDir: xcodes.systemDeveloperDir,
                        configDeveloperDir: project.id == session.selectedProjectID ? xcodes.configDeveloperDir : nil,
                        choice: project.developerDir
                    ),
                    xcodeSummary: project.id == session.selectedProjectID ? XcodeOptionMapper.summary(effective: xcodes.effectiveDeveloperDir, systemDeveloperDir: xcodes.systemDeveloperDir, installations: xcodes.installations) : nil,
                    onRedetect: { redetect(project) },
                    onRemove: { session.remove(id: project.id) }
                )
            }
            Button("Add Project…", systemImage: "plus") {
                addProject()
            }
            .controlSize(.small)
            .fixedSize()
        }
    }

    private func field(_ keyPath: WritableKeyPath<Project, String>, of project: Project) -> Binding<String> {
        Binding(
            get: { project[keyPath: keyPath] },
            set: { session.update(ProjectSettingsRowMapper.project(project, setting: keyPath, to: $0)) }
        )
    }

    private func xcodeChoice(of project: Project) -> Binding<String> {
        Binding(
            get: { project.developerDir ?? "" },
            set: { xcodes.choose($0, for: project) }
        )
    }

    private func redetect(_ project: Project) {
        guard let found = session.redetect(id: project.id) else { return }
        toaster.show(ProjectSettingsRowMapper.redetectMessage(for: found))
    }

    private func addProject() {
        guard let folder = FolderPicker.chooseFolder(
            directory: ProjectPath("~/Documents/Projects").url,
            prompt: "Add Project",
            message: "Choose the folder of an iOS project: the git checkout with the .xcodeproj or .xcworkspace"
        ) else { return }
        session.addProject(at: folder)
    }
}

#Preview {
    SettingsProjectsSection()
        .padding()
        .previewEnvironment()
}
