import SwiftUI
import DevHubDomain
import DevHubUI

struct NewPullRequestForm: View {
    @Environment(NewPullRequestStore.self) private var store
    @Environment(AppActions.self) private var appActions
    @Environment(AITextStore.self) private var aiText
    @Environment(\.codeHostWords) private var words

    var body: some View {
        if let draft = store.draft {
            content(draft, model: NewPullRequestMapper.model(for: draft, words: words))
        }
    }

    private func content(_ draft: NewPullRequestDraft, model: NewPullRequestFormModel) -> some View {
        SectionCard(model.cardTitle, systemImage: "arrow.triangle.pull", count: nil, isExpanded: nil) {
            AIWriteButton(
                model: AIWriteButtonMapper.model(
                    title: "Write with AI",
                    purpose: "writes the title and the description from the diff, the commits and the template",
                    defaultProvider: aiText.defaultProvider,
                    isRunning: aiText.isRunning(.newRequest(branch: draft.sourceBranch)),
                    isEnabled: draft.isLoading == false
                ),
                onPick: { provider in
                    aiText.writePullRequest(draft, provider: provider) { title, body in
                        guard store.draft?.sourceBranch == draft.sourceBranch else { return }
                        if title.isEmpty == false {
                            store.draft?.title = title
                        }
                        if body.isEmpty == false {
                            store.draft?.description = body
                        }
                    }
                },
                onStop: { aiText.stop(.newRequest(branch: draft.sourceBranch)) }
            )
        } content: {
            VStack(alignment: .leading, spacing: Space.s) {
                HStack(spacing: Space.s - 2) {
                    Text(draft.sourceBranch)
                        .font(Typo.mono)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .hintWhenTruncated(model.heading)
                    Image(systemName: "arrow.right")
                        .font(Typo.micro)
                        .foregroundStyle(.secondary)
                    Picker("Into", selection: binding(\.targetBranch)) {
                        ForEach(draft.targets, id: \.self) { Text($0).tag($0) }
                    }
                    .labelsHidden()
                    .fixedSize()
                    .hint("Target branch")
                    Spacer(minLength: 0)
                }
                TextField("Title", text: binding(\.title))
                    .textFieldStyle(.roundedBorder)
                PlainTextEditor(text: binding(\.description))
                    .frame(minHeight: 90, maxHeight: 180)
                    .overlay(RoundedRectangle(cornerRadius: Radius.small).stroke(Theme.border))
                FlowLayout(spacing: Space.s + 2, lineSpacing: Space.xs) {
                    Toggle("Draft", isOn: binding(\.isDraft))
                    if model.showsMergeOptions {
                        Toggle("Delete source branch after merge", isOn: binding(\.removeSourceBranch))
                        Toggle("Squash", isOn: binding(\.squash))
                    }
                }
                .toggleStyle(.checkbox)
                .font(Typo.meta)
                if draft.availableLabels.isEmpty == false {
                    FlowLayout(spacing: Space.s + 2, lineSpacing: Space.xs) {
                        Text("Labels")
                            .font(Typo.meta.weight(.semibold))
                            .foregroundStyle(.secondary)
                        ForEach(draft.availableLabels, id: \.self) { label in
                            Toggle(label, isOn: Binding(get: { draft.labels.contains(label) }, set: { _ in store.toggleLabel(label) }))
                                .toggleStyle(.checkbox)
                                .font(Typo.meta)
                        }
                    }
                }
                if let error = draft.error {
                    Text(error)
                        .font(Typo.meta)
                        .foregroundStyle(Tint.red.color)
                }
                HStack(spacing: Space.s) {
                    Button("\(words.openTitle) Instead") {
                        appActions.openNewPullRequest(for: draft.sourceBranch, target: draft.targetBranch)
                        store.cancel()
                    }
                    .buttonStyle(LinkButtonStyle(.secondary))
                    Spacer()
                    if let busyText = model.busyText {
                        ProgressView()
                            .controlSize(.mini)
                        Text(busyText)
                            .font(Typo.meta)
                            .foregroundStyle(.secondary)
                    }
                    Button("Cancel") { store.cancel() }
                    Button(model.createTitle) { appActions.createPullRequest() }
                        .buttonStyle(AccentButtonStyle())
                        .disabled(model.canCreate == false)
                        .hint(model.createHint)
                }
                .controlSize(.small)
            }
        }
    }

    private func binding<Value>(_ keyPath: WritableKeyPath<NewPullRequestDraft, Value>) -> Binding<Value> where Value: Equatable {
        Binding(
            get: { store.draft.map { $0[keyPath: keyPath] } ?? NewPullRequestDraft.preview[keyPath: keyPath] },
            set: { store.draft?[keyPath: keyPath] = $0 }
        )
    }
}

#Preview {
    NewPullRequestForm()
        .padding()
        .frame(width: 680)
        .previewEnvironment()
}
