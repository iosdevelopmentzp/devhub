import SwiftUI
import DevHubDomain
import DevHubUI

struct TestRunPanel: View {
    let model: TestRunPanelModel
    let onCancel: () -> Void
    let onDismiss: () -> Void
    let onRunAgain: () -> Void
    let onRunFailedAgain: () -> Void
    let onOpenFailure: (TestFailureRowModel) -> Void
    let onOpenSlowTest: (TestSlowRowModel) -> Void
    let onOpenAttachment: (String) -> Void
    let onOpenIssue: (BuildIssueRowModel) -> Void
    let onOpenResults: (String) -> Void
    let onFix: (AIProvider) -> Void

    @State private var showsAllFailures = false
    @State private var showsSlowest = false

    private static let collapsedCount = 5
    private static let detailIndent: CGFloat = 18

    var body: some View {
        SectionCard(model.title, systemImage: "checkmark.diamond", count: nil, isExpanded: nil) {
            StatusBadge(model: model.status, isLive: model.isRunning)
            if model.isRunning {
                IconButton(systemImage: "stop.fill", help: "Stop the tests", tint: .red, action: onCancel)
            } else {
                IconButton(systemImage: "xmark", help: "Hide the test result", action: onDismiss)
            }
        } content: {
            VStack(alignment: .leading, spacing: Space.m) {
                summary
                ForEach(model.sections, id: \.self) { section in
                    sectionView(section)
                }
                if model.isRunning == false {
                    footer
                }
            }
        }
    }

    @ViewBuilder
    private var summary: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            if let detail = model.detail {
                Text(detail)
                    .font(Typo.meta)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            if let step = model.step {
                HStack(spacing: Space.s - 2) {
                    ProgressView()
                        .controlSize(.mini)
                    Text(step)
                        .font(Typo.meta)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
        }
    }

    @ViewBuilder
    private func sectionView(_ section: TestRunPanelSection) -> some View {
        switch section {
        case .failures:
            if let title = model.failuresTitle {
                failureList(title)
            }
        case .issues:
            if let title = model.issuesTitle {
                BuildIssuesList(title: title, rows: model.issues, onOpen: onOpenIssue, onFix: nil)
            }
        case .slowest:
            if let title = model.slowestTitle {
                slowestList(title)
            }
        }
    }

    private func failureList(_ title: String) -> some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            HStack {
                Text(title)
                    .font(Typo.label.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                if model.failures.count > Self.collapsedCount {
                    Button(showsAllFailures ? "Show fewer" : "Show all \(model.failures.count)") {
                        showsAllFailures.toggle()
                    }
                    .buttonStyle(LinkButtonStyle(.accent))
                }
            }
            ForEach(showsAllFailures ? model.failures : Array(model.failures.prefix(Self.collapsedCount))) { row in
                Button {
                    onOpenFailure(row)
                } label: {
                    VStack(alignment: .leading, spacing: 1) {
                        HStack(alignment: .firstTextBaseline, spacing: Space.s - 2) {
                            Image(systemName: "xmark.circle.fill")
                                .font(Typo.meta)
                                .foregroundStyle(Tint.red.color)
                            if let test = row.test {
                                Text(test)
                                    .font(Typo.meta.weight(.medium))
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                            }
                            if let location = row.location {
                                Text(location)
                                    .font(Typo.mono)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                            Spacer(minLength: 0)
                        }
                        Text(row.message)
                            .font(Typo.meta)
                            .foregroundStyle(.secondary)
                            .lineLimit(3)
                            .multilineTextAlignment(.leading)
                            .padding(.leading, Self.detailIndent)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(row.path == nil)
                .hint(row.hint)
                if row.attachments.isEmpty == false {
                    attachments(row.attachments)
                        .padding(.leading, Self.detailIndent)
                }
            }
        }
    }

    private func attachments(_ rows: [TestAttachmentRowModel]) -> some View {
        FlowLayout(spacing: Space.s) {
            ForEach(rows) { attachment in
                Button {
                    onOpenAttachment(attachment.path)
                } label: {
                    if attachment.isImage {
                        VStack(alignment: .leading, spacing: 2) {
                            FileImage(path: attachment.path, maxHeight: 120)
                            Text(attachment.name)
                                .font(Typo.meta)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    } else {
                        Label(attachment.name, systemImage: "paperclip")
                            .font(Typo.meta)
                    }
                }
                .buttonStyle(.plain)
                .hint(attachment.hint)
            }
        }
    }

    private func slowestList(_ title: String) -> some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            Button {
                showsSlowest.toggle()
            } label: {
                Label(title, systemImage: showsSlowest ? "chevron.down" : "chevron.right")
                    .font(Typo.label.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .hint(showsSlowest ? "Hide the slowest tests" : "Show the \(model.slowest.count) slowest tests of this run")
            if showsSlowest {
                ForEach(model.slowest) { row in
                    Button {
                        onOpenSlowTest(row)
                    } label: {
                        HStack(spacing: Space.s - 2) {
                            Text(row.title)
                                .font(Typo.meta)
                                .lineLimit(1)
                                .truncationMode(.middle)
                            Spacer(minLength: Space.xs)
                            Text(row.durationText)
                                .font(Typo.meta.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                        .padding(.leading, Self.detailIndent)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .disabled(row.path == nil)
                }
            }
        }
    }

    private var footer: some View {
        HStack(spacing: Space.gutter) {
            Button("Run Again", systemImage: "arrow.clockwise", action: onRunAgain)
                .buttonStyle(LinkButtonStyle(.accent))
                .disabled(model.canRunAgain == false)
            if let title = model.runFailedTitle {
                Button(title, systemImage: "arrow.clockwise.circle", action: onRunFailedAgain)
                    .buttonStyle(LinkButtonStyle(.accent))
                    .fixedSize()
                    .hint("Runs only the failed tests with xcodebuild -only-testing")
            }
            if model.canFix {
                AIProviderMenu(title: "Fix with AI", systemImage: "sparkles", hint: "Writes the failed tests and the compiler errors into a prompt file and starts the tool in the terminal, inside this worktree", onPick: onFix)
            }
            if let bundle = model.resultBundlePath {
                Button("Open Results in Xcode", systemImage: "doc.richtext") {
                    onOpenResults(bundle)
                }
                .buttonStyle(LinkButtonStyle(.secondary))
                .hint("Opens the .xcresult bundle with every test, log and screenshot")
            }
        }
    }
}

#Preview {
    TestRunPanel(
        model: .preview,
        onCancel: {},
        onDismiss: {},
        onRunAgain: {},
        onRunFailedAgain: {},
        onOpenFailure: { _ in },
        onOpenSlowTest: { _ in },
        onOpenAttachment: { _ in },
        onOpenIssue: { _ in },
        onOpenResults: { _ in },
        onFix: { _ in }
    )
    .padding()
    .frame(width: 640)
}
