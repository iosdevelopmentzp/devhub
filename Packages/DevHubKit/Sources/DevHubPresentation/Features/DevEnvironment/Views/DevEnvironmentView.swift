import SwiftUI
import DevHubDomain
import DevHubUI

struct DevEnvironmentView: View {
    @Environment(ProjectSession.self) private var session
    @Environment(DevEnvironmentStore.self) private var store
    @Environment(AppActions.self) private var appActions
    @Environment(Toaster.self) private var toaster

    @State private var pathScope = DevEnvironmentPathScope.terminal
    @State private var isHomebrewExpanded = false

    var body: some View {
        VStack(spacing: 0) {
            DevEnvironmentToolbar(readAt: store.readAt, isReading: store.isReading) {
                Task { await store.refresh() }
            }
            Divider()
            if let notice = store.terminalNotice {
                NoticeBar(notice, systemImage: "info.circle.fill", tint: .orange, actionTitle: nil, action: nil)
            }
            ScrollView {
                VStack(spacing: Space.m) {
                    DevEnvironmentFindingsCard(findings: store.findings, hasRead: store.hasRead) { copy($0, label: "Command") }
                    DevEnvironmentToolsCard(sections: DevEnvironmentFilterMapper.sections(store.toolSections, query: query), filterText: query, onCopyPath: copyPath, onReveal: appActions.revealInFinder)
                    DevEnvironmentPathCard(scope: $pathScope, rows: DevEnvironmentFilterMapper.pathRows(pathRows, query: query), filterText: query, onCopyPath: copyPath, onReveal: appActions.openInFinder)
                    homebrew
                    DevEnvironmentShellFilesCard(rows: store.shellFileRows, onOpen: appActions.openFile, onCopyPath: copyPath)
                }
                .padding(Space.gutter)
                .contentColumn()
            }
        }
        .background(Theme.surface)
        .task {
            await store.open()
        }
        .onChange(of: isHomebrewExpanded) { _, isExpanded in
            guard isExpanded else { return }
            Task { await store.loadHomebrew() }
        }
    }

    private var query: String {
        session.searchText
    }

    private var pathRows: [DevEnvironmentPathRowModel]? {
        pathScope == .terminal ? store.terminalPathRows : store.appPathRows
    }

    private var homebrew: some View {
        DevEnvironmentHomebrewCard(
            isExpanded: $isHomebrewExpanded,
            state: store.homebrewState,
            outdatedState: store.outdatedState,
            model: store.homebrewModel,
            filter: { DevEnvironmentFilterMapper.matches($0, query: query) },
            isFiltering: DevEnvironmentFilterMapper.isFiltering(query),
            onCheckOutdated: { Task { await store.checkOutdated() } },
            onRetry: { Task { await store.retryHomebrew() } },
            onCopy: { copy($0, label: "Text") }
        )
    }

    private func copyPath(_ path: String) {
        copy(path, label: "Path")
    }

    private func copy(_ value: String, label: String) {
        toaster.copy(value, label: label)
    }
}

#Preview {
    DevEnvironmentView()
        .previewEnvironment()
}
