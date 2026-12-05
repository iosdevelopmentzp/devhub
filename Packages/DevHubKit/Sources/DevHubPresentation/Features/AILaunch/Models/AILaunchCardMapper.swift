import Foundation
import DevHubDomain

enum AILaunchCardMapper {
    static func model(
        request: AILaunchRequest,
        settings: AILaunchSettings,
        choice: AILaunchChoice,
        terminal: String,
        runsIn: AILaunchRunsIn,
        defaultSessionName: String
    ) -> AILaunchCardModel {
        let tool = choice.tool ?? settings.tool
        let passesFlags = AILaunchCommandPolicy.passesFlags(settings.commands[tool] ?? "")
        let template = choice.instruction ?? settings.instruction
        return AILaunchCardModel(
            title: request.label ?? AILaunchTouchpointText.launchTitle(request.touchpoint, count: request.count),
            tool: tool,
            runsIn: runsIn,
            terminal: terminal,
            openTitle: "Open in \(terminal)",
            sessionName: choice.sessionName ?? defaultSessionName,
            showsRemoteControl: tool == .claude && passesFlags,
            remoteControl: choice.remoteControl ?? settings.remoteControl,
            flagsNote: passesFlags ? nil : "The command of \(AILaunchTouchpointText.toolTitle(tool)) in ai.commands has no {flags}. The session name, Remote Control and the session folder are not passed.",
            attachments: request.attachments.map { attachment(for: $0, isOn: choice.attachmentIDs?.contains($0.id) ?? settings.attach.contains($0.kind)) },
            factsSummary: AILaunchFactsPolicy.summary(request.facts),
            instruction: PlaceholderExpander.expand(template, values: request.values, encodesForURL: false),
            instructionTemplate: template,
            instructionSource: AILaunchTouchpointText.source(settings.instructionSource),
            canCustomize: request.touchpoint != .session
        )
    }

    static func defaultText(edited: String, in model: AILaunchCardModel) -> String {
        edited == model.instruction ? model.instructionTemplate : edited
    }

    static func attachmentIDs(toggling id: String, isOn: Bool, in model: AILaunchCardModel) -> Set<String> {
        var ids = Set(model.attachments.filter(\.isOn).map(\.id))
        if isOn {
            ids.insert(id)
        } else {
            ids.remove(id)
        }
        return ids
    }

    static func attachment(for attachment: AIAttachment, isOn: Bool) -> AILaunchCardAttachment {
        let masked = attachment.kind.redactsText ? " · secrets masked" : ""
        let detail: String
        switch attachment.content {
        case .lines(let lines):
            detail = "\(lines.count.formatted()) lines" + masked
        case .text(let text):
            detail = text.count > AIAttachmentPolicy.promptCharacterLimit ? "file" + masked : "in the prompt"
        case .file:
            detail = attachment.kind == .resultBundle ? "link to the bundle" : "copy" + masked
        case .link(let address):
            detail = address
        }
        return AILaunchCardAttachment(id: attachment.id, title: attachment.title, detail: detail, icon: icon(for: attachment.kind), isOn: isOn)
    }

    private static func icon(for kind: AIAttachmentKind) -> String {
        switch kind {
        case .testPictures, .screenshot: "photo"
        case .links, .ciArtifacts: "link"
        case .resultBundle: "shippingbox"
        case .crashReport: "exclamationmark.triangle"
        default: "doc.text"
        }
    }
}
