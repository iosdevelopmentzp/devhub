import SwiftUI
import DevHubDomain
import DevHubUI

struct DevEnvironmentHomebrewCard: View {
    @Binding var isExpanded: Bool
    let state: DevEnvironmentHomebrewState
    let outdatedState: DevEnvironmentOutdatedState
    let model: DevEnvironmentHomebrewModel?
    let filter: (DevEnvironmentPackageRowModel) -> Bool
    let isFiltering: Bool
    let onCheckOutdated: () -> Void
    let onRetry: () -> Void
    let onCopy: (String) -> Void

    @State private var showsOnRequest = true
    @State private var showsDependencies = false
    @State private var showsCasks = true

    var body: some View {
        SectionCard("Homebrew", systemImage: "mug", count: model?.count, isExpanded: $isExpanded) {
            if model != nil {
                Button(outdatedState == .checking ? "Checking…" : "Check for Newer Versions", action: onCheckOutdated)
                    .controlSize(.small)
                    .disabled(outdatedState == .checking)
                    .hint(DevEnvironmentText.outdatedHelp)
                    .fixedSize()
            }
        } content: {
            content
        }
    }

    @ViewBuilder
    private var content: some View {
        switch state {
        case .idle, .loading:
            HStack(spacing: Space.s) {
                ProgressView()
                    .controlSize(.small)
                Text("Reading Homebrew…")
                    .font(Typo.body)
                    .foregroundStyle(.secondary)
            }
        case .failed(let message):
            HStack(spacing: Space.s) {
                Text(message)
                    .font(Typo.body)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                Button("Try Again", action: onRetry)
                    .controlSize(.small)
                    .fixedSize()
            }
        case .loaded:
            if let model {
                loaded(model)
            }
        }
    }

    private func loaded(_ model: DevEnvironmentHomebrewModel) -> some View {
        VStack(alignment: .leading, spacing: Space.s) {
            Text(model.summary)
                .font(Typo.mono)
                .textSelection(.enabled)
            Text(DevEnvironmentText.homebrewHelp)
                .font(Typo.label)
                .foregroundStyle(.secondary)
            outdated(model)
            DevEnvironmentPackageList(title: "Installed by you", rows: model.onRequest.filter(filter), isExpanded: expanded($showsOnRequest), onCopy: onCopy)
            DevEnvironmentPackageList(title: "Installed as a dependency", rows: model.dependencies.filter(filter), isExpanded: expanded($showsDependencies), onCopy: onCopy)
            DevEnvironmentPackageList(title: "Apps and fonts (casks)", rows: model.casks.filter(filter), isExpanded: expanded($showsCasks), onCopy: onCopy)
        }
    }

    @ViewBuilder
    private func outdated(_ model: DevEnvironmentHomebrewModel) -> some View {
        if case .failed(let message) = outdatedState {
            Text(message)
                .font(Typo.label)
                .foregroundStyle(.orange)
                .fixedSize(horizontal: false, vertical: true)
        }
        if let text = model.outdatedText {
            Text(text)
                .font(Typo.label.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
        }
        if let rows = model.outdated, rows.isEmpty == false {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(rows) { row in
                    DevEnvironmentPackageRow(model: row, onCopy: onCopy)
                    Divider()
                }
            }
        }
    }

    private func expanded(_ binding: Binding<Bool>) -> Binding<Bool> {
        guard isFiltering else { return binding }
        return .constant(true)
    }
}

#Preview {
    @Previewable @State var isExpanded = true
    DevEnvironmentHomebrewCard(
        isExpanded: $isExpanded,
        state: .loaded(DevEnvironmentHomebrew(prefix: "/opt/homebrew", version: "4.6.3", onRequest: [], dependencies: [], casks: [])),
        outdatedState: .idle,
        model: .preview,
        filter: { _ in true },
        isFiltering: false,
        onCheckOutdated: {},
        onRetry: {},
        onCopy: { _ in }
    )
    .padding()
    .frame(width: 640)
}
