import Foundation
import DevHubDomain
import DevHubUI

enum PaletteMapper {
    static let limit = 60

    static func items(from sources: PaletteSources, actionTitle: (CatalogAction) -> String) -> [PaletteItem] {
        tabItems(sources) + projectItems(sources) + actionItems(sources, title: actionTitle) + simulatorItems(sources) + branchItems(sources)
            + makeActiveItems(sources) + worktreeItems(sources) + pullRequestItems(sources) + sessionItems(sources) + newSessionItems(sources) + [keepAwakeItem(sources), keepDisplayOnItem(sources), settingsItem]
    }

    static func commandLineItem(query: String, folder: String) -> PaletteItem? {
        guard query.hasPrefix(">") else { return nil }
        let command = String(query.dropFirst()).trimmed
        return PaletteItem(
            id: "commandLine",
            title: command.isEmpty ? "Type a command after >" : "Run \(command)",
            subtitle: "In the command line, in \(folder.abbreviatingHome)",
            systemImage: "apple.terminal",
            section: "Command line",
            command: .runInCommandLine(command)
        )
    }

    static func commandLineGroup(query: String, folder: String) -> PaletteGroup? {
        commandLineItem(query: query, folder: folder).map { PaletteGroup(title: $0.section, items: [$0]) }
    }

    static func groups(for items: [PaletteItem], query: String, recents: PaletteRecents) -> [PaletteGroup] {
        guard PaletteHighlight.words(in: query).isEmpty else {
            return grouped(matches(items, query: query))
        }
        let itemsByID = Dictionary(items.map { ($0.id, $0) }) { first, _ in first }
        let recent = recents.ids.compactMap { itemsByID[$0] }
        let recentIDs = Set(recent.map(\.id))
        let others = items.filter { recentIDs.contains($0.id) == false }.prefix(limit - recent.count)
        let recentGroup = recent.isEmpty ? [] : [PaletteGroup(title: PaletteGroup.recentTitle, items: recent)]
        return recentGroup + grouped(Array(others))
    }

    static func grouped(_ items: [PaletteItem]) -> [PaletteGroup] {
        var sections: [String] = []
        var itemsBySection: [String: [PaletteItem]] = [:]
        for item in items {
            if itemsBySection[item.section] == nil {
                sections.append(item.section)
            }
            itemsBySection[item.section, default: []].append(item)
        }
        return sections.map { PaletteGroup(title: $0, items: itemsBySection[$0] ?? []) }
    }

    static func matches(_ items: [PaletteItem], query: String) -> [PaletteItem] {
        let words = query.lowercased().split(whereSeparator: \.isWhitespace).map(String.init)
        guard words.isEmpty == false else { return Array(items.prefix(limit)) }
        let found = items.enumerated().compactMap { index, item -> (rank: Int, index: Int, item: PaletteItem)? in
            let title = item.title.lowercased()
            let text = "\(title) \(item.subtitle.lowercased()) \(item.section.lowercased())"
            guard words.allSatisfy(text.contains) else { return nil }
            let rank = title.hasPrefix(words[0]) ? 0 : title.contains(words[0]) ? 1 : 2
            return (rank, index, item)
        }
        return found.sorted { ($0.rank, $0.index) < ($1.rank, $1.index) }.prefix(limit).map(\.item)
    }

    private static let settingsItem = PaletteItem(id: "settings", title: "Settings", subtitle: "Open the settings of DevHub", systemImage: "gearshape", section: "Tabs", command: .openSettings)

    private static func keepAwakeItem(_ sources: PaletteSources) -> PaletteItem {
        let card = KeepAwakeCardMapper.model(isActive: sources.isKeepAwakeOn, keepsDisplayOn: sources.keepsDisplayOn)
        return PaletteItem(
            id: "keepAwake",
            title: sources.isKeepAwakeOn ? "Let the Mac sleep" : "Keep Mac awake",
            subtitle: card.subtitle,
            systemImage: card.systemImage,
            section: "Actions",
            command: .toggleKeepAwake
        )
    }

    private static func keepDisplayOnItem(_ sources: PaletteSources) -> PaletteItem {
        let card = KeepAwakeCardMapper.model(isActive: sources.isKeepAwakeOn, keepsDisplayOn: sources.keepsDisplayOn)
        return PaletteItem(
            id: "keepDisplayOn",
            title: sources.keepsDisplayOn ? "Let the Display Sleep" : KeepAwakeCardMapper.displayTitle,
            subtitle: card.displayNote,
            systemImage: "display",
            section: "Actions",
            command: .toggleKeepDisplayOn
        )
    }

    private static func projectItems(_ sources: PaletteSources) -> [PaletteItem] {
        ProjectSwitchMapper.items(projects: sources.projects, selectedID: sources.selectedProjectID)
            .filter { $0.isSelected == false }
            .compactMap { item in
                guard let project = sources.projects.first(where: { $0.id == item.id }) else { return nil }
                return PaletteItem(
                    id: "project:\(item.id)",
                    title: "Switch to project \(item.title)",
                    subtitle: [item.shortcutText, project.path.abbreviatingHome].compactMap { $0 }.joined(separator: " · "),
                    systemImage: "shippingbox",
                    section: "Projects",
                    command: .selectProject(item.id)
                )
            }
    }

    private static func tabItems(_ sources: PaletteSources) -> [PaletteItem] {
        sources.tabs.map { tab in
            PaletteItem(id: "tab:\(tab.id.rawValue)", title: tab.title, subtitle: "Show the tab", systemImage: tab.systemImage, section: "Tabs", command: .showTab(tab.id))
        }
    }

    private static func actionItems(_ sources: PaletteSources, title: (CatalogAction) -> String) -> [PaletteItem] {
        sources.actions.map { action in
            PaletteItem(
                id: "action:\(action.id)",
                title: title(action),
                subtitle: action.resolved.map { $0.config.subtitle ?? $0.origin.fileName } ?? "Built-in action",
                systemImage: action.resolved?.config.icon ?? "bolt",
                section: "Actions",
                command: .runAction(action)
            )
        }
    }

    private static func simulatorItems(_ sources: PaletteSources) -> [PaletteItem] {
        sources.simulators.flatMap { simulator -> [PaletteItem] in
            let state = simulator.isPhysical ? (simulator.state == .booted ? "connected device" : "device, not connected") : (simulator.state == .booted ? "booted" : "shut down")
            var items = [
                PaletteItem(id: "run:\(simulator.id)", title: "Build & Run on \(simulator.name)", subtitle: state, systemImage: "play.fill", section: "Simulators", command: .buildAndRun(on: simulator.id))
            ]
            if simulator.id != sources.targetID {
                items.append(PaletteItem(id: "target:\(simulator.id)", title: "Make \(simulator.name) the target", subtitle: state, systemImage: "scope", section: "Simulators", command: .selectTarget(simulator.id)))
            }
            return items
        }
    }

    private static func branchItems(_ sources: PaletteSources) -> [PaletteItem] {
        let checkedOut = Set(sources.worktrees.compactMap(\.branch))
        return sources.branches.filter { $0 != sources.currentBranch }.flatMap { branch -> [PaletteItem] in
            let build = PaletteItem(id: "build:\(branch)", title: "Build & Run \(branch)", subtitle: "On the target simulator, once", systemImage: "play", section: "Branches", command: .buildBranch(branch))
            guard checkedOut.contains(branch) == false else { return [build] }
            return [
                PaletteItem(id: "switch:\(branch)", title: "Switch \(sources.contextTarget) to \(branch)", subtitle: "git switch in the active checkout", systemImage: "arrow.triangle.branch", section: "Branches", command: .switchBranch(branch)),
                build,
                PaletteItem(id: "worktree:\(branch)", title: "Create a worktree for \(branch)", subtitle: "Local branch", systemImage: "plus.square.on.square", section: "Branches", command: .createWorktree(branch)),
            ]
        }
    }

    private static func makeActiveItems(_ sources: PaletteSources) -> [PaletteItem] {
        sources.worktrees.filter { $0.path != sources.activePath && $0.isMissing == false }.map { worktree in
            let name = worktree.isMain ? "main checkout" : "worktree \(worktree.displayName)"
            return PaletteItem(
                id: "active:\(worktree.id)",
                title: "Make \(name) active",
                subtitle: "Home, Git, scripts and the palette work in \(ProjectPath(worktree.path).abbreviated)",
                systemImage: "scope",
                section: "Worktrees",
                command: .makeActive(worktree.path)
            )
        }
    }

    private static func worktreeItems(_ sources: PaletteSources) -> [PaletteItem] {
        sources.worktrees.filter { $0.kind != .main }.flatMap { worktree in
            let name = worktree.branch ?? URL(fileURLWithPath: worktree.path).lastPathComponent
            return [
                PaletteItem(id: "open:\(worktree.id)", title: "Open worktree \(name)", subtitle: ProjectPath(worktree.path).abbreviated, systemImage: "folder", section: "Worktrees", command: .openFolder(worktree.path)),
                PaletteItem(id: "buildwt:\(worktree.id)", title: "Build & Run worktree \(name)", subtitle: ProjectPath(worktree.path).abbreviated, systemImage: "play", section: "Worktrees", command: .buildWorktree(worktree.id)),
            ]
        }
    }

    private static func pullRequestItems(_ sources: PaletteSources) -> [PaletteItem] {
        sources.pullRequests.map { request in
            PaletteItem(
                id: "pr:\(request.iid)",
                title: "\(sources.requestNumber(request.iid)) \(request.title)",
                subtitle: "\(request.sourceBranch) → \(request.targetBranch) · \(request.author)",
                systemImage: "arrow.triangle.merge",
                section: "Pull requests",
                command: .showPullRequest(request.iid)
            )
        }
    }

    private static func sessionItems(_ sources: PaletteSources) -> [PaletteItem] {
        let available = sources.sessions.filter(\.folderExists)
        let favorites = available.filter { sources.favoriteSessionIDs.contains($0.id) }
        let others = available.filter { sources.favoriteSessionIDs.contains($0.id) == false }
        return (favorites + others).prefix(20).map { session in
            let isFavorite = sources.favoriteSessionIDs.contains(session.id)
            let provider = AISessionRowMapper.title(for: session.provider)
            return PaletteItem(
                id: "session:\(session.id)",
                title: "Resume \(session.title)",
                subtitle: isFavorite ? "Favorite · \(provider) · \(session.folderName)" : "\(provider) · \(session.folderName)",
                systemImage: isFavorite ? "star.fill" : "sparkles",
                section: "AI sessions",
                command: .resumeSession(command: session.terminalCommand, folder: session.cwd, title: "Resumed \(AISessionRowMapper.title(for: session.provider)) session")
            )
        }
    }

    private static func newSessionItems(_ sources: PaletteSources) -> [PaletteItem] {
        guard sources.projects.contains(where: { $0.id == sources.selectedProjectID }) else { return [] }
        return AIProvider.allCases.map { provider in
            PaletteItem(
                id: "newsession:\(provider.rawValue)",
                title: "Start \(AISessionRowMapper.toolTitle(for: provider)) in the \(sources.contextTarget)",
                subtitle: "A new session in \(sources.activePath.abbreviatingHome)",
                systemImage: "plus.bubble",
                section: "AI sessions",
                command: .startSession(provider: provider, folder: sources.activePath)
            )
        }
    }
}
