import SwiftUI
import DevHubDomain
import DevHubUI

struct PullRequestsFilterMenu: View {
    @Environment(PullRequestsStore.self) private var pullRequests
    @Environment(\.codeHostWords) private var words

    let showsLabel: Bool

    var body: some View {
        Group {
            if showsLabel {
                Menu {
                    content
                } label: {
                    Label(title, systemImage: icon)
                }
            } else {
                Menu {
                    content
                } label: {
                    Image(systemName: icon)
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
            }
        }
        .foregroundStyle(pullRequests.filter.isActive ? Color.accentColor : .primary)
        .fixedSize()
        .hint("Filter by target branch, labels, author, assignee, reviewer, conflicts, ready to merge. A click on a label in a row filters by it too.")
    }

    @ViewBuilder
    private var content: some View {
        @Bindable var pullRequests = pullRequests
        let options = pullRequests.filterOptions
        Picker("Target branch", selection: $pullRequests.filter.targetBranch) {
            Text("Any target branch").tag(String?.none)
            ForEach(options.targetBranches, id: \.self) { branch in
                Text(branch).tag(String?.some(branch))
            }
        }
        Menu(labelsTitle(pullRequests.filter)) {
            if options.labels.isEmpty {
                Text("No labels in the loaded \(words.requests)")
            }
            ForEach(options.labels, id: \.self) { label in
                Toggle(label, isOn: labelBinding(label))
            }
            if pullRequests.filter.labels.isEmpty == false {
                Divider()
                Button("Any label") { pullRequests.filter.labels = [] }
            }
        }
        Picker("Author", selection: $pullRequests.filter.author) {
            Text("Any author").tag(String?.none)
            ForEach(options.authors, id: \.self) { author in
                Text(author).tag(String?.some(author))
            }
        }
        Picker("Assignee", selection: $pullRequests.filter.assignee) {
            Text("Any assignee").tag(String?.none)
            ForEach(options.assignees, id: \.self) { assignee in
                Text(assignee).tag(String?.some(assignee))
            }
        }
        Picker("Reviewer", selection: $pullRequests.filter.reviewer) {
            Text("Any reviewer").tag(String?.none)
            ForEach(options.reviewers, id: \.self) { reviewer in
                Text(reviewer).tag(String?.some(reviewer))
            }
        }
        Divider()
        Toggle("Only with conflicts", isOn: $pullRequests.filter.onlyConflicts)
        Toggle("Only ready to merge", isOn: $pullRequests.filter.onlyReady)
        Divider()
        Button("Clear Filters") { pullRequests.clearFilter() }
            .disabled(pullRequests.filter.isActive == false)
    }

    private var title: String {
        PullRequestFilterChipMapper.menuTitle(for: pullRequests.filter)
    }

    private var icon: String {
        pullRequests.filter.isActive ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle"
    }

    private func labelsTitle(_ filter: PullRequestFilter) -> String {
        filter.labels.isEmpty ? "Labels" : "Labels (\(filter.labels.count))"
    }

    private func labelBinding(_ label: String) -> Binding<Bool> {
        Binding(
            get: { pullRequests.filter.labels.contains(label) },
            set: { _ in pullRequests.toggleLabel(label) }
        )
    }
}

#Preview {
    PullRequestsFilterMenu(showsLabel: true)
        .previewEnvironment()
        .padding()
}
