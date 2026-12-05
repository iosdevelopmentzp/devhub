import SwiftUI
import DevHubDomain
import DevHubUI

struct ProjectDependenciesToolbar: View {
    let countText: String
    @Binding var mode: ProjectDependencyViewMode
    let managers: [ProjectDependencyManagerFilter]
    @Binding var manager: ProjectDependencyManagerFilter
    let isReading: Bool
    let onRefresh: () -> Void

    var body: some View {
        ScreenToolbar {
            Text(countText)
                .font(Typo.meta)
                .foregroundStyle(.secondary)
                .fixedSize()
            SegmentedTabs(
                selection: $mode,
                items: [SegmentedTabItem(id: .tree, title: "Tree"), SegmentedTabItem(id: .list, title: "List")],
                style: .track
            )
            .fixedSize()
            if managers.isEmpty == false {
                Picker("Manager", selection: $manager) {
                    ForEach(managers, id: \.self) { filter in
                        Text(ProjectDependencyText.filterTitle(filter)).tag(filter)
                    }
                }
                .labelsHidden()
                .pickerStyle(.menu)
                .fixedSize()
                .hint("Show the packages of one manager")
            }
        } trailing: {
            TabSearchField()
            IconButton(systemImage: "arrow.clockwise", help: "Read the package files again", action: onRefresh)
                .disabled(isReading)
        }
    }
}

#Preview {
    ProjectDependenciesToolbar(
        countText: "14 packages · 6 direct",
        mode: .constant(.tree),
        managers: ProjectDependencyManagerFilter.allCases,
        manager: .constant(.all),
        isReading: false,
        onRefresh: {}
    )
    .frame(width: 640)
    .previewEnvironment()
}
