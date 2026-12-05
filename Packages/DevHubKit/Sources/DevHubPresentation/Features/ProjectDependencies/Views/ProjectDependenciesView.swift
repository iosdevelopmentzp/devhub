import SwiftUI
import DevHubDomain
import DevHubUI

struct ProjectDependenciesView: View {
    @Environment(ProjectSession.self) private var session
    @Environment(ProjectDependenciesStore.self) private var store
    @Environment(Toaster.self) private var toaster

    var body: some View {
        VStack(spacing: 0) {
            ProjectDependenciesToolbar(
                countText: store.countText,
                mode: Binding(get: { store.mode }, set: { store.setMode($0) }),
                managers: store.managers,
                manager: Binding(get: { store.manager }, set: { store.setManager($0) }),
                isReading: store.isReading
            ) {
                Task { await store.refresh() }
            }
            Divider()
            list
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(Theme.surface)
        .animation(Motion.fold, value: store.selectedRowID)
        .task {
            store.setQuery(session.searchText)
            await store.appear()
        }
        .onDisappear {
            store.disappear()
        }
        .onChange(of: session.searchText) { _, text in
            store.setQuery(text)
        }
    }

    private var list: some View {
        ListState(
            failure: nil,
            isLoading: store.hasRead == false,
            loadingTitle: "Reading the package files…",
            empty: store.isEmpty ? ListMessage("No package files", systemImage: "shippingbox", description: ProjectDependencyText.lookedFor) : nil,
            noResultsFor: store.hasNoMatch ? store.query : nil
        ) {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    if store.findings.isEmpty == false {
                        ProjectDependencyFindingsCard(findings: store.findings, onCopy: { toaster.copy($0, label: "Command") }) { id in
                            store.select(dependencyID: id)
                        }
                        .padding(Space.gutter)
                    }
                    ForEach(store.sections) { section in
                        if let title = section.title {
                            ListSectionHeader(title, detail: section.detail) {
                                EmptyView()
                            }
                        }
                        ForEach(section.rows) { row in
                            rowView(row)
                        }
                    }
                }
                .padding(.bottom, Space.s)
                .contentColumn()
            }
        }
    }

    @ViewBuilder
    private func rowView(_ row: ProjectDependencyRowModel) -> some View {
        ProjectDependencyRow(model: row) {
            store.toggle(row.id)
        } onSelect: {
            store.select(row.id)
        }
        if row.isSelected, let details = store.details {
            ProjectDependencyDetailsCard(model: details) { toaster.copy($0, label: "Text") }
                .padding(.leading, Space.gutter + CGFloat(row.depth) * Space.l + Space.l + Space.s)
                .padding(.trailing, Space.gutter)
                .padding(.bottom, Space.s)
        }
        Divider()
            .padding(.leading, 56)
    }
}

#Preview {
    ProjectDependenciesView()
        .previewEnvironment()
}
