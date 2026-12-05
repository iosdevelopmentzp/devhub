import Foundation
import DevHubDomain
import DevHubUI

enum AILaunchButtonMapper {
    static func model(
        request: AILaunchRequest,
        settings: AILaunchSettings,
        step: AILaunchStep?,
        current: AILaunchRecord?,
        earlier: AILaunchRecord?,
        terminal: String,
        runsIn: AILaunchRunsIn,
        checksFirst: Bool
    ) -> AILaunchButtonModel? {
        guard settings.isEnabled else { return nil }
        let touchpoint = request.touchpoint
        let tool = settings.tool
        let session = touchpoint == .session ? nil : current
        let state: AILaunchState
        let hint: String
        if let step {
            state = .preparing(progress: progress(step, runsIn: runsIn, terminal: terminal))
            hint = ""
        } else if let session {
            state = .sessionExists(label: "Resume in \(AILaunchTouchpointText.toolName(session.tool))", shortLabel: "Resume")
            hint = "Resumes “\(session.sessionName)” in \(terminal). It started \(session.startedAt.relativeDescription). The menu has Start a New Session."
        } else {
            state = .ready
            hint = readyHint(request: request, settings: settings, terminal: terminal, runsIn: runsIn)
        }
        return AILaunchButtonModel(
            label: settings.label ?? AILaunchTouchpointText.label(touchpoint, count: request.count, tool: tool),
            shortLabel: settings.label ?? AILaunchTouchpointText.shortLabel(touchpoint, tool: tool),
            toolName: AILaunchTouchpointText.toolName(tool),
            state: state,
            hint: hint,
            menu: menu(touchpoint: touchpoint, label: settings.label, session: session, earlier: earlier),
            resumes: session,
            checksFirst: checksFirst
        )
    }

    static func progress(_ step: AILaunchStep, runsIn: AILaunchRunsIn, terminal: String) -> String {
        switch step {
        case .checkout: runsIn.createsWorktree ? "Creating the worktree…" : "Preparing the session…"
        case .writing: "Preparing the session…"
        case .opening: "Opening \(terminal)…"
        }
    }

    static func readyHint(request: AILaunchRequest, settings: AILaunchSettings, terminal: String, runsIn: AILaunchRunsIn) -> String {
        let tool = AILaunchTouchpointText.toolTitle(settings.tool)
        var parts: [String] = []
        if runsIn.createsWorktree {
            parts.append("Creates a worktree for \(runsIn.name), then opens \(tool) in \(terminal) there.")
        } else {
            parts.append("Opens \(tool) in \(terminal), in \(runsIn.sentence).")
        }
        let sent = sentItems(request: request, attach: settings.attach)
        if sent.isEmpty == false {
            parts.append("Sends \(joined(sent)).")
        }
        if request.touchpoint != .session {
            parts.append("⌥-click to check or change it first.")
        }
        return parts.joined(separator: " ")
    }

    private static func sentItems(request: AILaunchRequest, attach: Set<AIAttachmentKind>) -> [String] {
        var items: [String] = []
        let summary = AILaunchFactsPolicy.summary(request.facts)
        if summary.isEmpty == false {
            items.append(summary)
        }
        for attachment in request.attachments where attach.contains(attachment.kind) {
            switch attachment.content {
            case .lines(let lines): items.append("the \(attachment.title) (\(lines.count.formatted()) lines)")
            case .text, .file: items.append("the \(attachment.title)")
            case .link: items.append("the link to the \(attachment.title)")
            }
        }
        return items
    }

    private static func menu(touchpoint: AILaunchTouchpoint, label: String?, session: AILaunchRecord?, earlier: AILaunchRecord?) -> [AILaunchMenuEntry] {
        let verb = label ?? AILaunchTouchpointText.verb(touchpoint)
        var entries = AIProvider.allCases.sorted { $0 == .claude && $1 != .claude }.map { tool in
            AILaunchMenuEntry.launch(tool, title: touchpoint == .session ? "Start \(AILaunchTouchpointText.toolTitle(tool))" : "\(verb) with \(AILaunchTouchpointText.toolTitle(tool))")
        }
        guard touchpoint != .session else { return entries }
        entries += [.checkFirst, .copyPrompt]
        if session != nil {
            entries.append(.startNewSession)
        } else if let earlier {
            entries.append(.resumeEarlier(earlier))
        }
        entries.append(.customize)
        return entries
    }

    private static func joined(_ items: [String]) -> String {
        guard items.count > 1, let last = items.last else { return items.first ?? "" }
        return items.dropLast().joined(separator: ", ") + " and " + last
    }
}
