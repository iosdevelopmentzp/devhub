import SwiftUI
import DevHubDomain
import DevHubUI

struct CustomTabView: View {
    @Environment(ConfigStore.self) private var config
    @Environment(ConfigActionsStore.self) private var store

    let tab: TabConfig

    @State private var width: CGFloat = 0

    var body: some View {
        let sections = CustomTabMapper.sections(for: tab, resolved: config.resolved, placed: store.actions(for: .tab(tab.id)), isVisible: store.isVisible)
        let item = ActionItemContext(tabID: tab.id, inputs: store.tabInputValues(for: tab))
        VStack(spacing: 0) {
            ScreenToolbar {
                Text(CountText.invariant(sections.count, "sections"))
                    .font(Typo.meta)
                    .foregroundStyle(.secondary)
                    .fixedSize()
            } trailing: {
                TabSearchField()
            }
            Divider()
            if (tab.inputs ?? []).isEmpty == false {
                CustomTabInputsBar(tab: tab)
                Divider()
            }
            ScrollView {
                VStack(alignment: .leading, spacing: Space.l) {
                    if sections.isEmpty {
                        Text("This tab has no sections. Add actions or a source script in .devhub/tabs/\(tab.id).json.")
                            .font(Typo.meta)
                            .foregroundStyle(.secondary)
                    }
                    ForEach(sections) { section in
                        switch section.content {
                        case let .actions(actions, missing):
                            CustomTabActionsSection(title: section.title, actions: actions, missing: missing, slot: "tab.\(tab.id):\(section.id)", item: item, width: width)
                        case let .source(action, refresh):
                            CustomTabSourceSection(title: section.title, action: action, refresh: refresh, item: item)
                        case let .missingSource(script):
                            VStack(alignment: .leading, spacing: Space.s) {
                                SectionHeader(section.title)
                                Label("No script \(script) in the .devhub folders", systemImage: "exclamationmark.triangle.fill")
                                    .font(Typo.meta)
                                    .foregroundStyle(Tint.red.color)
                            }
                        }
                    }
                    CustomTabHistorySection(tabID: tab.id)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .onGeometryChange(for: CGFloat.self) { proxy in
                    proxy.size.width
                } action: { newWidth in
                    width = newWidth
                }
                .padding(Space.gutter)
            }
        }
    }
}

#Preview {
    CustomTabView(tab: TabConfig(id: "qa", title: "QA", sections: [TabSection(title: "Project", actions: ["builtin.terminal"])]))
        .previewEnvironment()
}
