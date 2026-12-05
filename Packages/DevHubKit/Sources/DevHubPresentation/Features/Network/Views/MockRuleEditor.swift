import SwiftUI
import DevHubDomain
import DevHubUI

struct MockRuleEditor: View {
    let rule: MockRule
    let onSave: (MockRule) -> Void
    let onCancel: () -> Void

    @State private var draft: MockRuleDraft

    init(rule: MockRule, onSave: @escaping (MockRule) -> Void, onCancel: @escaping () -> Void) {
        self.rule = rule
        self.onSave = onSave
        self.onCancel = onCancel
        _draft = State(initialValue: MockRuleDraft(rule: rule))
    }

    var body: some View {
        SectionCard("Edit rule", systemImage: "pencil") {
            fields
        }
        .controlSize(.small)
        .padding(.leading, Space.gutter + NetworkRequestRow.methodWidth + Space.s)
        .padding(.trailing, Space.gutter)
        .padding(.vertical, Space.s)
        .background(Theme.base)
    }

    private var fields: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            HStack(spacing: Space.s) {
                FieldLabel("Request")
                Picker("Method", selection: $draft.method) {
                    ForEach(MockRuleDraft.methods, id: \.self) { method in
                        Text(method).tag(method)
                    }
                }
                .labelsHidden()
                .fixedSize()
                TextField("/v1/path, * for one segment, ** for any", text: $draft.path)
                    .font(Typo.mono)
                    .textFieldStyle(.roundedBorder)
                    .hint("Exact path, or a pattern: * matches one segment, ** matches any number of segments")
                TextField("query (optional)", text: $draft.query)
                    .font(Typo.mono)
                    .textFieldStyle(.roundedBorder)
                    .frame(maxWidth: 160)
                    .hint("Every key=value pair here must be in the request query. A key without a value only has to be present.")
            }
            HStack(spacing: Space.s) {
                FieldLabel("GraphQL")
                TextField("operation name (optional), * allowed", text: $draft.operationName)
                    .font(Typo.mono)
                    .textFieldStyle(.roundedBorder)
                    .hint("The rule matches only a GraphQL request with this operation name, for example GetProfile or Get*. Leave it empty for REST.")
            }
            HStack(spacing: Space.s) {
                FieldLabel("Action")
                Picker("Action", selection: $draft.kind) {
                    ForEach(MockRuleDraft.Kind.allCases) { kind in
                        Text(kind.title).tag(kind)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
                Spacer(minLength: Space.s)
                Text("Delay, ms")
                    .font(Typo.meta)
                    .foregroundStyle(.secondary)
                TextField("0", text: $draft.delayMilliseconds)
                    .font(Typo.mono)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 64)
            }
            switch draft.kind {
            case .respond:
                respondFields
            case .patch:
                patchFields
            }
            HStack(spacing: Space.s) {
                if let error = draft.validationError {
                    Text(error)
                        .font(Typo.meta)
                        .foregroundStyle(Tint.red.color)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: Space.s)
                Button("Cancel", action: onCancel)
                    .fixedSize()
                Button("Save Rule") {
                    guard let saved = draft.rule(id: rule.id, isEnabled: rule.isEnabled) else { return }
                    onSave(saved)
                }
                .buttonStyle(AccentButtonStyle())
                .fixedSize()
                .disabled(draft.validationError != nil)
            }
        }
    }

    private var respondFields: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            HStack(spacing: Space.s) {
                FieldLabel("Status")
                TextField("200", text: $draft.status)
                    .font(Typo.mono)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 64)
                Text("Content-Type")
                    .font(Typo.meta)
                    .foregroundStyle(.secondary)
                TextField("application/json", text: $draft.contentType)
                    .font(Typo.mono)
                    .textFieldStyle(.roundedBorder)
            }
            editor(text: $draft.body, height: 160)
        }
    }

    private var patchFields: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            editor(text: $draft.patchLines, height: 100)
            Text("One change per line: data.profile.isVIP = true, or remove data.banner. Use [0] for array items. Values are JSON; other text becomes a string.")
                .font(Typo.meta)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func editor(text: Binding<String>, height: CGFloat) -> some View {
        PlainTextEditor(text: text)
            .padding(Space.xs)
            .frame(height: height)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: Radius.small, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Radius.small, style: .continuous).stroke(Theme.border))
    }
}

#Preview {
    MockRuleEditor(rule: MockRuleFactory.newRule(id: UUID()), onSave: { _ in }, onCancel: {})
        .previewEnvironment()
        .frame(width: 720)
}
