import SwiftUI
import DevHubDomain
import DevHubUI

struct PipelineJobRow: View {
    @Environment(AppActions.self) private var appActions
    @Environment(Toaster.self) private var toaster
    @Environment(\.codeHostWords) private var words

    let model: PipelineJobRowModel
    let onToggleLog: () -> Void
    let onRetry: () -> Void
    let onApprove: () -> Void
    let onToggleDetails: () -> Void
    let onToggleTestMessage: (_ testID: String) -> Void
    let onToggleArtifacts: () -> Void
    let onDownloadArtifacts: () -> Void

    @State private var isConfirmingApprove = false

    private static let detailIndent: CGFloat = Space.gutter + Space.l + Space.s
    private static let logHeight: CGFloat = 240

    var body: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            RowContainer(verticalPadding: Space.xs) { isHovered in
                summary(isHovered: isHovered)
            }
            Group {
                if isConfirmingApprove {
                    InlineConfirmation(
                        "Approve \(model.title)? The jobs that wait for it start.",
                        confirmTitle: "Approve",
                        confirmRole: nil,
                        systemImage: "checkmark.seal",
                        tint: .green,
                        onCancel: { isConfirmingApprove = false },
                        onConfirm: {
                            isConfirmingApprove = false
                            onApprove()
                        }
                    )
                }
                if let noteText = model.noteText {
                    Text(noteText)
                        .font(Typo.meta)
                        .foregroundStyle(.secondary)
                }
                if model.isDetailsOpen {
                    details
                }
                if model.isArtifactsOpen, let artifacts = model.artifacts {
                    artifactsView(artifacts)
                }
                if model.isLogOpen, let log = model.log {
                    logView(log)
                }
            }
            .padding(.leading, Self.detailIndent)
            .padding(.trailing, Space.gutter)
        }
        .animation(Motion.fold, value: isConfirmingApprove)
        .animation(Motion.fold, value: model.isDetailsOpen)
        .animation(Motion.fold, value: model.isArtifactsOpen)
    }

    @ViewBuilder
    private var hoverActions: some View {
        if model.canApprove {
            IconButton(systemImage: "checkmark.seal", help: model.approveHint, tint: .green) {
                isConfirmingApprove = true
            }
            .disabled(model.isBusy || isConfirmingApprove)
        }
        if model.canShowLog {
            IconButton(systemImage: model.isLogOpen ? "doc.text.fill" : "doc.text", help: model.isLogOpen ? "Hide the log" : model.logHint) {
                onToggleLog()
            }
        }
        if model.canRetry {
            IconButton(systemImage: "arrow.clockwise", help: model.retryHint) {
                onRetry()
            }
            .disabled(model.isBusy)
        }
        if model.canShowArtifacts {
            IconButton(systemImage: model.isArtifactsOpen ? "paperclip.circle.fill" : "paperclip", help: model.isArtifactsOpen ? "Hide the artifacts" : "Show the artifacts of this job (circleci job artifact)") {
                onToggleArtifacts()
            }
        }
        if model.url != nil {
            IconButton(systemImage: "globe", help: "Open this \(words.job) in the browser") {
                appActions.open(model.url)
            }
        }
        if let launch = model.launch {
            AILaunchPoint(request: launch, largestForm: .icon)
        }
    }

    private var hoverActionCount: Int {
        [model.canApprove, model.canShowLog, model.canRetry, model.canShowArtifacts, model.url != nil, model.launch != nil].filter { $0 }.count
    }

    @ViewBuilder
    private var details: some View {
        if let failureText = model.failureText {
            Text(failureText)
                .font(Typo.meta)
                .foregroundStyle(.red)
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
        }
        ForEach(model.steps) { step in
            stepLine(step)
        }
        ForEach(model.failedTests) { test in
            FailedTestLine(model: test) {
                onToggleTestMessage(test.id)
            }
        }
    }

    private func summary(isHovered: Bool) -> some View {
        HStack(spacing: Space.s) {
            Image(systemName: model.icon)
                .font(Typo.label)
                .foregroundStyle(model.tint.color)
                .frame(width: Space.l)
                .hint(model.statusText)
            Text(model.title)
                .font(Typo.rowTitle)
                .lineLimit(1)
                .hintWhenTruncated(model.title)
            if model.status != .success, model.status != .failed {
                Text(model.statusText)
                    .font(Typo.meta)
                    .foregroundStyle(.secondary)
                    .fixedSize()
            }
            if let durationText = model.durationText {
                Text(durationText)
                    .font(Typo.meta.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .fixedSize()
                    .hint("How long the \(words.job) ran")
            }
            if let allowedToFailText = model.allowedToFailText {
                Tag(allowedToFailText, tint: .orange, systemImage: "exclamationmark.triangle")
                    .hint("A failure of this \(words.job) does not fail the \(words.checks)")
            }
            if let flakyTag = model.flakyTag {
                ModelTag(model: flakyTag)
            }
            if let detailsTitle = model.detailsTitle {
                detailsToggle(detailsTitle)
            }
            HoverActions(isVisible: isHovered || isConfirmingApprove, count: hoverActionCount, spacing: 2) {
                hoverActions
            }
            Spacer(minLength: 0)
            if model.isBusy {
                ProgressView()
                    .controlSize(.small)
            }
        }
    }

    private func detailsToggle(_ title: String) -> some View {
        Button(action: onToggleDetails) {
            HStack(spacing: Space.xs - 1) {
                Image(systemName: model.isDetailsOpen ? "chevron.down" : "chevron.right")
                    .font(Typo.micro)
                Text(title)
                    .font(Typo.meta)
            }
            .foregroundStyle(.secondary)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .fixedSize()
        .hint(model.detailsHint)
    }

    private func stepLine(_ step: PipelineJobRowModel.Step) -> some View {
        HStack(spacing: Space.s - 2) {
            Image(systemName: step.icon)
                .font(Typo.micro)
                .foregroundStyle(step.tint.color)
                .frame(width: Space.m)
            Text(step.title)
                .font(Typo.meta)
                .lineLimit(1)
                .hintWhenTruncated(step.title)
            if let exitText = step.exitText {
                Text(exitText)
                    .font(Typo.mono)
                    .foregroundStyle(.red)
            }
            Spacer(minLength: 4)
            if let durationText = step.durationText {
                Text(durationText)
                    .font(Typo.meta.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .fixedSize()
            }
        }
    }

    @ViewBuilder
    private func artifactsView(_ artifacts: PipelineJobRowModel.Artifacts) -> some View {
        switch artifacts {
        case .loading:
            ProgressView("Reading the artifacts…")
                .controlSize(.small)
        case .failure(let message):
            Text(message)
                .font(Typo.meta)
                .foregroundStyle(.red)
        case .loaded(let rows):
            VStack(alignment: .leading, spacing: Space.xs - 1) {
                if rows.isEmpty {
                    Text("This job stored no artifacts")
                        .font(Typo.meta)
                        .foregroundStyle(.secondary)
                }
                ForEach(rows) { row in
                    HStack(spacing: Space.s - 2) {
                        Image(systemName: "doc")
                            .font(Typo.micro)
                            .foregroundStyle(.secondary)
                            .frame(width: Space.m)
                        Text(row.path)
                            .font(Typo.mono)
                            .lineLimit(1)
                            .truncationMode(.middle)
                            .hintWhenTruncated(row.path)
                            .copyOnClick(row.path, label: "Artifact path")
                        Spacer(minLength: 4)
                        if row.url != nil {
                            IconButton(systemImage: "globe", help: "Open this artifact in the browser") {
                                appActions.open(row.url)
                            }
                        }
                    }
                }
                if rows.isEmpty == false {
                    downloadLine
                }
            }
        }
    }

    @ViewBuilder
    private var downloadLine: some View {
        HStack(spacing: Space.m) {
            if let downloadTitle = model.downloadTitle {
                Button(downloadTitle, systemImage: "arrow.down.circle") {
                    onDownloadArtifacts()
                }
                .buttonStyle(LinkButtonStyle(.accent))
                .disabled(downloadTitle != "Download All")
                .hint("Download every artifact of this job into ~/Downloads/DevHub Artifacts (circleci job artifact -o)")
            }
            if let downloadFolder = model.downloadFolder {
                Button("Show in Finder", systemImage: "folder") {
                    appActions.openInFinder(path: downloadFolder)
                }
                .buttonStyle(LinkButtonStyle(.accent))
                .hint(downloadFolder)
            }
            if let downloadFailure = model.downloadFailure {
                Text(downloadFailure)
                    .font(Typo.meta)
                    .foregroundStyle(.red)
                    .lineLimit(1)
                    .hintWhenTruncated(downloadFailure)
            }
        }
        .font(Typo.meta)
    }

    @ViewBuilder
    private func logView(_ log: JobLogState) -> some View {
        switch log {
        case .loading:
            ProgressView("Reading the log…")
                .controlSize(.small)
        case .failure(let message):
            Text(message)
                .font(Typo.meta)
                .foregroundStyle(.red)
        case .loaded(let text):
            VStack(alignment: .trailing, spacing: Space.xs) {
                ScrollView {
                    Text(text.isEmpty ? "The log is empty" : text)
                        .font(Typo.mono)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(Space.s)
                }
                .defaultScrollAnchor(.bottom)
                .frame(maxHeight: Self.logHeight)
                .background(Theme.subtle, in: RoundedRectangle(cornerRadius: Radius.small, style: .continuous))
                Button("Copy Log", systemImage: "doc.on.doc") {
                    toaster.copy(text, label: "Log")
                }
                .buttonStyle(LinkButtonStyle(.accent))
            }
        }
    }
}

#Preview {
    VStack(alignment: .leading, spacing: Space.m) {
        PipelineJobRow(model: .preview, onToggleLog: {}, onRetry: {}, onApprove: {}, onToggleDetails: {}, onToggleTestMessage: { _ in }, onToggleArtifacts: {}, onDownloadArtifacts: {})
        PipelineJobRow(model: .previewCircleCI, onToggleLog: {}, onRetry: {}, onApprove: {}, onToggleDetails: {}, onToggleTestMessage: { _ in }, onToggleArtifacts: {}, onDownloadArtifacts: {})
    }
    .previewEnvironment()
    .padding()
    .frame(width: 560)
}
