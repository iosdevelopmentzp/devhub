import SwiftUI

package struct ListState<Content: View>: View {
    private let failure: ListMessage?
    private let isLoading: Bool
    private let loadingTitle: String
    private let empty: ListMessage?
    private let searchText: String?
    private let content: Content

    package init(
        failure: ListMessage?,
        isLoading: Bool,
        loadingTitle: String,
        empty: ListMessage?,
        noResultsFor searchText: String?,
        @ViewBuilder content: () -> Content
    ) {
        self.failure = failure
        self.isLoading = isLoading
        self.loadingTitle = loadingTitle
        self.empty = empty
        self.searchText = searchText
        self.content = content()
    }

    package var body: some View {
        if let failure {
            EmptyStateView(message: failure)
        } else if isLoading {
            loading
        } else if let empty {
            EmptyStateView(message: empty)
        } else if let searchText {
            EmptyStateView(message: .noResults(for: searchText))
        } else {
            content
        }
    }

    private var loading: some View {
        VStack(alignment: .leading, spacing: 0) {
            if loadingTitle.isEmpty == false {
                Text(loadingTitle)
                    .font(Typo.meta)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, Space.gutter)
                    .padding(.top, Space.s)
            }
            SkeletonRows()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }
}

#Preview("Failure") {
    ListState(
        failure: .failure("Cannot read worktrees", description: "git worktree list failed") {},
        isLoading: false,
        loadingTitle: "Reading worktrees…",
        empty: nil,
        noResultsFor: nil
    ) {
        Text("Content")
    }
    .frame(width: 480, height: 320)
}

#Preview("Loading") {
    ListState(failure: nil, isLoading: true, loadingTitle: "Reading worktrees…", empty: nil, noResultsFor: nil) {
        Text("Content")
    }
    .frame(width: 480, height: 320)
}

#Preview("Empty") {
    ListState(
        failure: nil,
        isLoading: false,
        loadingTitle: "",
        empty: ListMessage("No worktrees", systemImage: "square.stack.3d.up", description: "Create one from a branch."),
        noResultsFor: nil
    ) {
        Text("Content")
    }
    .frame(width: 480, height: 320)
}

#Preview("No results") {
    ListState(failure: nil, isLoading: false, loadingTitle: "", empty: nil, noResultsFor: "ABC-26") {
        Text("Content")
    }
    .frame(width: 480, height: 320)
}
