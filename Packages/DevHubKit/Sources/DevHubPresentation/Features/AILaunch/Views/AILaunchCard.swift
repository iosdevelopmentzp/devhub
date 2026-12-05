import SwiftUI
import DevHubDomain
import DevHubUI

struct AILaunchCard: View {
    @Environment(AILaunchStore.self) private var launcher
    let request: AILaunchRequest
    let onClose: () -> Void

    @State private var choice = AILaunchChoice()
    @State private var model: AILaunchCardModel?
    @State private var instruction = ""
    @State private var sessionName = ""
    @State private var factsText: String?

    static let width: CGFloat = 380

    var body: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            if let model {
                header(model)
                Divider()
                place(model)
                session(model)
                if model.attachments.isEmpty == false {
                    attachments(model)
                }
                prompt(model)
                Divider()
                actions(model)
            }
        }
        .padding(Space.l)
        .frame(width: Self.width, alignment: .leading)
        .onAppear(perform: load)
        .onChange(of: choice) {
            model = launcher.cardModel(for: request, choice: choice)
        }
    }

    private func header(_ model: AILaunchCardModel) -> some View {
        VStack(alignment: .leading, spacing: Space.s) {
            HStack(spacing: Space.s) {
                AILaunchMark(isPulsing: launcher.isPreparing(request), isMuted: false, font: Typo.title)
                Text(model.title)
                    .font(Typo.title)
                    .lineLimit(1)
            }
            Picker("Tool", selection: Binding(get: { model.tool }, set: { choice.tool = $0 })) {
                ForEach(AIProvider.allCases.sorted { $0 == .claude && $1 != .claude }, id: \.self) { tool in
                    Text(AILaunchTouchpointText.toolTitle(tool)).tag(tool)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            if launcher.defaults.tool != model.tool {
                Button("Use as Default") {
                    launcher.useAsDefault(model.tool)
                }
                .buttonStyle(.link)
                .font(Typo.meta)
            }
        }
    }

    private func place(_ model: AILaunchCardModel) -> some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            HStack(spacing: Space.xs) {
                Text(model.runsIn.createsWorktree ? "Creates a worktree for" : "Runs in:")
                    .foregroundStyle(.secondary)
                Image(systemName: model.runsIn.icon)
                    .foregroundStyle(model.runsIn.icon == "house" ? Color.secondary : Tint.orange.color)
                Text(model.runsIn.name)
                    .font(Typo.mono)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            HStack(spacing: Space.xs) {
                Text("Opens in:")
                    .foregroundStyle(.secondary)
                Text(model.terminal)
            }
        }
        .font(Typo.label)
    }

    private func session(_ model: AILaunchCardModel) -> some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            HStack(spacing: Space.s) {
                Text("Session")
                    .font(Typo.label)
                    .foregroundStyle(.secondary)
                TextField("Session name", text: $sessionName)
                    .textFieldStyle(.roundedBorder)
                    .font(Typo.label)
                    .onSubmit { choice.sessionName = sessionName }
            }
            if model.showsRemoteControl {
                Toggle("Remote Control", isOn: Binding(get: { model.remoteControl }, set: { choice.remoteControl = $0 }))
                    .toggleStyle(.checkbox)
                    .font(Typo.label)
                    .hint("Makes the session reachable from your other devices through the account of the tool")
            }
            if let note = model.flagsNote {
                Text(note)
                    .font(Typo.meta)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func attachments(_ model: AILaunchCardModel) -> some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            Text("Attachments")
                .font(Typo.label.weight(.semibold))
            ForEach(model.attachments) { attachment in
                AILaunchCardAttachmentRow(model: attachment) { isOn in
                    choice.attachmentIDs = AILaunchCardMapper.attachmentIDs(toggling: attachment.id, isOn: isOn, in: model)
                }
            }
        }
    }

    private func prompt(_ model: AILaunchCardModel) -> some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            HStack(spacing: Space.s) {
                Text("Prompt")
                    .font(Typo.label.weight(.semibold))
                PlainTag(model.instructionSource)
                Spacer(minLength: 0)
            }
            if model.factsSummary.isEmpty == false {
                HStack(spacing: Space.s) {
                    Text(model.factsSummary)
                        .font(Typo.meta)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    Button(factsText == nil ? "Show" : "Hide", action: toggleFacts)
                        .buttonStyle(.link)
                        .font(Typo.meta)
                }
                if let factsText {
                    ScrollView {
                        Text(factsText)
                            .font(Typo.mono)
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(maxHeight: 120)
                    .background(Theme.subtle, in: RoundedRectangle(cornerRadius: Radius.small, style: .continuous))
                }
            }
            PlainTextEditor(text: $instruction, fontSize: 11)
                .frame(height: 96)
                .padding(Space.xs)
                .background(Theme.subtle, in: RoundedRectangle(cornerRadius: Radius.small, style: .continuous))
        }
    }

    private func actions(_ model: AILaunchCardModel) -> some View {
        HStack(spacing: Space.s) {
            Menu("Save as My Default") {
                Button("For This Project") {
                    launcher.saveAsDefault(AILaunchCardMapper.defaultText(edited: instruction, in: model), touchpoint: request.touchpoint, layer: .user)
                }
                Button("For Every Project") {
                    launcher.saveAsDefault(AILaunchCardMapper.defaultText(edited: instruction, in: model), touchpoint: request.touchpoint, layer: .global)
                }
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
            .font(Typo.label)
            .disabled(model.canCustomize == false)
            Spacer(minLength: 0)
            Button("Copy Prompt") {
                launcher.copyPrompt(request, choice: finalChoice)
            }
            Button(model.openTitle) {
                launcher.launch(request, choice: finalChoice)
                onClose()
            }
            .buttonStyle(AccentButtonStyle())
            .keyboardShortcut(.defaultAction)
            .disabled(launcher.isPreparing(request))
        }
        .font(Typo.label)
    }

    private var finalChoice: AILaunchChoice {
        var final = choice
        final.instruction = instruction
        final.sessionName = sessionName.trimmed.isEmpty ? nil : sessionName
        return final
    }

    private func load() {
        let built = launcher.cardModel(for: request, choice: choice)
        model = built
        instruction = built.instruction
        sessionName = built.sessionName
    }

    private func toggleFacts() {
        guard factsText == nil else {
            factsText = nil
            return
        }
        Task {
            factsText = await launcher.factsText(for: request)
        }
    }
}

#Preview {
    AILaunchCard(request: PresentationAssembly.previewLaunchRequest(.buildErrors), onClose: {})
        .previewEnvironment()
}
