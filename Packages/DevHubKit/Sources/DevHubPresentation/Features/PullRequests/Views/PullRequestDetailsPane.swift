import SwiftUI
import DevHubUI

struct PullRequestDetailsPane: View {
    @Environment(\.codeHostWords) private var words

    let model: PullRequestRowModel?
    let details: PullRequestDetailsModel?
    let isPickingLaunch: Bool
    let findShortcut: PullRequestDetailsFindShortcut
    let detailActions: PullRequestDetailActions
    let onRequestLaunch: () -> Void
    let onCancelLaunch: () -> Void
    let onAction: (PullRequestActionModel.Kind) -> Void
    let onMerge: (_ kind: PullRequestActionModel.Kind, _ squash: Bool, _ removeSourceBranch: Bool) -> Void

    @State private var isFinding = false
    @FocusState private var isFindFocused: Bool

    var body: some View {
        if let model, let details {
            ScrollViewReader { proxy in
                VStack(spacing: 0) {
                    PullRequestDetailsHeader(
                        row: model,
                        isPickingLaunch: isPickingLaunch,
                        detailActions: detailActions,
                        onRequestLaunch: onRequestLaunch,
                        onCancelLaunch: onCancelLaunch,
                        onAction: onAction,
                        onMerge: onMerge
                    )
                    PullRequestDetailsAnchorBar(chips: loaded(details)?.anchors ?? [], onSelect: { scroll(proxy, to: $0) }) {
                        trailing(details)
                    }
                    Divider()
                    if isFinding, let loaded = loaded(details) {
                        DiffFindBar(model: loaded.find, focus: $isFindFocused, onChange: detailActions.setFindQuery, onStep: { detailActions.stepFind($0, loaded.find.matches) }, onClose: closeFind)
                        Divider()
                    }
                    content(model: model, details: details)
                }
                .environment(\.diffScrollProxy, proxy)
            }
            .background {
                Button("Find", action: openFind)
                    .keyboardShortcut("f", modifiers: findShortcut.modifiers)
                    .frame(width: 0, height: 0)
                    .opacity(0)
                    .accessibilityHidden(true)
            }
        } else {
            EmptyStateView(
                message: ListMessage(
                    "No \(words.request) selected",
                    systemImage: "sidebar.right",
                    description: "Click a \(words.request) on the left to read its description, threads and files here."
                )
            )
        }
    }

    @ViewBuilder
    private func trailing(_ details: PullRequestDetailsModel) -> some View {
        if loaded(details)?.isRefreshing == true {
            ProgressView()
                .controlSize(.small)
        }
        ToggleIconButton(systemImage: "magnifyingglass", help: "Find text in the diffs of this \(words.request) (\(findShortcut.symbol))", isOn: isFinding) {
            if isFinding {
                closeFind()
            } else {
                openFind()
            }
        }
        IconButton(systemImage: "arrow.clockwise", help: "Read the \(words.request) again from \(words.name): description, threads, \(words.checks) and files. Viewed marks, open files and layouts stay.", action: detailActions.refresh)
            .disabled(loaded(details)?.isRefreshing == true)
        if let openWindow = detailActions.openWindow {
            IconButton(systemImage: "macwindow", help: "Open this \(words.request) in its own window that stays open after the panel closes", action: openWindow)
        }
    }

    private func content(model: PullRequestRowModel, details: PullRequestDetailsModel) -> some View {
        ScrollView {
            PullRequestDetailsView(
                model: details,
                actions: detailActions.withoutWindow
            )
            .coordinateSpace(.named(DiffViewport.coordinateSpace))
        }
        .modifier(DiffViewportModifier {
            if let loaded = loaded(details) {
                PinnedFileHeader(files: loaded.files, actions: detailActions.withoutWindow)
            }
        })
        .background(Theme.base)
        .id(model.id)
    }

    private func loaded(_ details: PullRequestDetailsModel) -> PullRequestDetailsModel.Loaded? {
        guard case .loaded(let loaded) = details.content else { return nil }
        return loaded
    }

    private func scroll(_ proxy: ScrollViewProxy, to anchor: PullRequestDetailsAnchor) {
        withAnimation(Motion.standard) {
            proxy.scrollTo(anchor.scrollID, anchor: .top)
        }
    }

    private func openFind() {
        isFinding = true
        Task { isFindFocused = true }
    }

    private func closeFind() {
        detailActions.endFind()
        isFinding = false
    }
}

#Preview {
    PullRequestDetailsPane(model: .preview, details: .preview, isPickingLaunch: false, findShortcut: .splitPane, detailActions: .preview, onRequestLaunch: {}, onCancelLaunch: {}, onAction: { _ in }, onMerge: { _, _, _ in })
        .previewEnvironment()
        .frame(width: 720, height: 820)
}
