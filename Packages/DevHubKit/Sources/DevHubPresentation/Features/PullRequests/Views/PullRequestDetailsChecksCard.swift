import SwiftUI
import DevHubDomain
import DevHubUI

struct PullRequestDetailsChecksCard: View {
    @Environment(AppActions.self) private var appActions
    @Environment(\.codeHostWords) private var words
    @Environment(\.diffScrollProxy) private var scrollProxy

    let loaded: PullRequestDetailsModel.Loaded
    let actions: PullRequestDetailActions

    @State private var openOverride: Bool?
    @State private var confirmingCancelWorkflowID: String?

    var body: some View {
        SectionCard(words.checksTitle, systemImage: "checklist", count: nil, isExpanded: isOpen) {
            if isOpen.wrappedValue {
                headerControls
            } else if let foldedText = loaded.checksFoldedText {
                Label(foldedText, systemImage: "checkmark.circle.fill")
                    .font(Typo.label.weight(.medium))
                    .foregroundStyle(Tint.green.color)
                    .lineLimit(1)
                    .hint("Every \(words.job) passed. Click the title to show them.")
            }
        } content: {
            VStack(alignment: .leading, spacing: Space.s) {
                if let notice = loaded.ciNotice {
                    NoticeBar(notice.text, systemImage: "wrench.and.screwdriver", tint: Tint.orange.color, actionTitle: "Run in Terminal") {
                        actions.runCISetup(notice.command)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: Radius.small, style: .continuous))
                    .hint(notice.command)
                }
                if loaded.failedJobs.isEmpty == false {
                    failedLinks
                }
                if loaded.stages.isEmpty == false {
                    FlowSteps(steps: loaded.stages, style: .compact) { id in
                        withAnimation(Motion.standard) {
                            scrollProxy?.scrollTo(PipelineJobGroupModel.scrollID(id), anchor: .top)
                        }
                    }
                    .padding(.vertical, Space.xs)
                }
                if loaded.jobGroups.isEmpty == false {
                    jobs
                } else if loaded.pipelineTag == nil, loaded.failedJobs.isEmpty {
                    Text("No \(words.checks) for the last commit")
                        .font(Typo.meta)
                        .foregroundStyle(.secondary)
                }
                if let historyTitle = loaded.ciHistoryTitle {
                    ciHistory(title: historyTitle)
                }
            }
            .animation(Motion.fold, value: confirmingCancelWorkflowID)
            .animation(Motion.fold, value: loaded.showsCIHistory)
        }
    }

    private var isOpen: Binding<Bool> {
        Binding(
            get: { openOverride ?? (loaded.checksFoldedText == nil) },
            set: { openOverride = $0 }
        )
    }

    private var headerControls: some View {
        HStack(spacing: Space.s) {
            if let pipeline = loaded.pipelineTag {
                Button {
                    appActions.open(loaded.pipelineURL)
                } label: {
                    ModelTag(model: pipeline)
                }
                .buttonStyle(.plain)
            }
            if let duration = loaded.pipelineDurationText {
                Text(duration)
                    .font(Typo.meta.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .fixedSize()
            }
            if loaded.canCancelPipeline {
                Button("Cancel", systemImage: "stop.circle", action: actions.cancelPipeline)
                    .controlSize(.small)
                    .fixedSize()
                    .hint("\(words.cancelChecksTitle): stop the running \(words.checks) of the last commit")
            }
            if let autoRerun = loaded.autoRerun {
                autoRerunControl(autoRerun)
            }
            if let hint = loaded.ciDiagnosticsHint {
                Menu {
                    Button("Copy CI Diagnostics", systemImage: "doc.on.clipboard", action: actions.copyCIDiagnostics)
                    Button("Save CI Diagnostics…", systemImage: "square.and.arrow.down", action: actions.saveCIDiagnostics)
                } label: {
                    Image(systemName: "stethoscope")
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
                .hint(hint)
            }
        }
    }

    private var failedLinks: some View {
        FlowLayout(spacing: Space.s - 2) {
            Text("Failed:")
                .font(Typo.label.weight(.semibold))
                .foregroundStyle(Tint.red.color)
            ForEach(loaded.failedJobs, id: \.self) { job in
                Button(job.title) {
                    appActions.open(job.url)
                }
                .buttonStyle(LinkButtonStyle(.accent))
                .disabled(job.url == nil)
                .hint("Open the \(words.job) log in \(words.name)")
            }
        }
    }

    private var jobs: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            Text(loaded.jobsTitle)
                .font(Typo.meta)
                .foregroundStyle(.secondary)
            ForEach(loaded.jobGroups) { group in
                VStack(alignment: .leading, spacing: 0) {
                    if let title = group.title {
                        groupHeader(group, title: title)
                            .id(PipelineJobGroupModel.scrollID(group.id))
                    }
                    if let workflowID = group.workflowID, confirmingCancelWorkflowID == workflowID {
                        InlineConfirmation(
                            "Cancel the workflow \(group.title ?? "CircleCI")? Its running jobs stop.",
                            confirmTitle: "Cancel Workflow",
                            confirmRole: .destructive,
                            onCancel: { confirmingCancelWorkflowID = nil },
                            onConfirm: {
                                confirmingCancelWorkflowID = nil
                                actions.cancelWorkflow(workflowID)
                            }
                        )
                    }
                    ForEach(group.jobs) { job in
                        PipelineJobRow(
                            model: job,
                            onToggleLog: { job.jobID.map(actions.toggleJobLog) },
                            onRetry: { job.jobID.map { actions.retryJob($0, job.title) } },
                            onApprove: { job.jobID.map { actions.approveJob($0, job.title) } },
                            onToggleDetails: { actions.toggleJobDetails(job.id) },
                            onToggleTestMessage: actions.toggleTestMessage,
                            onToggleArtifacts: { job.jobID.map(actions.toggleJobArtifacts) },
                            onDownloadArtifacts: { job.jobID.map { actions.downloadArtifacts($0, job.title) } }
                        )
                    }
                }
            }
            .padding(.horizontal, -Space.gutter)
        }
    }

    private func groupHeader(_ group: PipelineJobGroupModel, title: String) -> some View {
        HStack(spacing: Space.s - 2) {
            Image(systemName: group.icon)
                .font(Typo.meta)
                .foregroundStyle(group.tint.color)
                .frame(width: Space.l)
            Text(title)
                .font(Typo.label.weight(.semibold))
                .lineLimit(1)
            if let sourceText = group.sourceText {
                PlainTag(sourceText, systemImage: "circle.dotted.circle")
                    .hint("The jobs of this workflow come from the circleci tool")
            }
            Text(group.statusText)
                .font(Typo.meta)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            if let workflowID = group.workflowID {
                Spacer(minLength: Space.xs)
                if group.isBusy {
                    ProgressView()
                        .controlSize(.small)
                }
                if group.canRerunFailed {
                    Button("Re-run Failed", systemImage: "arrow.clockwise") {
                        actions.rerunWorkflow(workflowID, true)
                    }
                    .hint(group.rerunFailedHint)
                }
                if group.canRerunAll {
                    Button("Re-run All", systemImage: "arrow.counterclockwise") {
                        actions.rerunWorkflow(workflowID, false)
                    }
                    .hint(group.rerunAllHint)
                }
                if group.canCancel {
                    Button("Cancel", systemImage: "stop.circle") {
                        confirmingCancelWorkflowID = workflowID
                    }
                    .disabled(confirmingCancelWorkflowID == workflowID)
                    .hint(group.cancelHint)
                }
            }
        }
        .buttonStyle(LinkButtonStyle(.accent))
        .padding(.horizontal, Space.gutter)
        .padding(.top, Space.s)
        .padding(.bottom, Space.xs)
        .hint(group.workflowID == nil ? "Stage \(title): \(group.statusText)" : "Workflow \(title): \(group.statusText)")
    }

    @ViewBuilder
    private func autoRerunControl(_ model: PullRequestDetailsModel.AutoRerun) -> some View {
        if let notice = model.notice {
            Text(notice)
                .font(Typo.meta)
                .foregroundStyle(model.noticeTint.color)
                .lineLimit(1)
                .truncationMode(.middle)
                .hint(model.noticeHint)
        }
        if model.isOn {
            Button(model.title, systemImage: model.icon, action: actions.stopAutoRerun)
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
                .fixedSize()
                .hint(model.hint)
        } else {
            Menu {
                ForEach(model.choices, id: \.self) { choice in
                    Button(choice.title) {
                        actions.startAutoRerun(choice.count)
                    }
                }
                Divider()
                Toggle(model.onlyFlakyTitle, isOn: Binding(get: { model.onlyFlaky }, set: { actions.setAutoRerunOnlyFlaky($0) }))
            } label: {
                Label(model.title, systemImage: model.icon)
                    .font(Typo.label)
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
            .hint(model.hint)
        }
    }

    private func ciHistory(title: String) -> some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            HStack(spacing: Space.s) {
                Button {
                    actions.toggleCIHistory()
                } label: {
                    HStack(spacing: Space.xs) {
                        Image(systemName: loaded.showsCIHistory ? "chevron.down" : "chevron.right")
                            .font(Typo.micro)
                        Text(title)
                            .font(Typo.label.weight(.semibold))
                    }
                    .foregroundStyle(.secondary)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .hint("The CircleCI workflows DevHub read for this \(words.request) before, with their failed tests")
                if loaded.showsCIHistory {
                    Button("Forget") {
                        actions.clearCIHistory()
                    }
                    .buttonStyle(LinkButtonStyle(.secondary))
                    .hint("Remove the saved runs of this \(words.request) from DevHub")
                }
            }
            if loaded.showsCIHistory {
                ForEach(loaded.ciHistory) { record in
                    CIHistoryRow(model: record, onToggle: { actions.toggleCIHistoryRun(record.id) }, onToggleTestMessage: actions.toggleTestMessage)
                        .padding(.leading, Space.m)
                }
            }
        }
        .padding(.top, Space.xs)
    }
}

#Preview {
    if case .loaded(let loaded) = PullRequestDetailsModel.preview.content {
        PullRequestDetailsChecksCard(loaded: loaded, actions: .preview)
            .previewEnvironment()
            .padding()
            .frame(width: 640)
    }
}
