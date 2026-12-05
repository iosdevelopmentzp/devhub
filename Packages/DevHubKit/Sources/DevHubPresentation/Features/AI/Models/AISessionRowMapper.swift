import Foundation
import DevHubDomain
import DevHubUI

enum AISessionRowMapper {
    static func model(for item: AISession, isFavorite: Bool, activity: AIActivity?) -> AISessionRowModel {
        let name = title(for: item.provider)
        let isOpen = AIActivityBadgeMapper.isOpen(activity)
        return AISessionRowModel(
            id: item.id,
            title: item.title,
            icon: icon(for: item.provider),
            iconTint: item.folderExists ? .orange : .secondary,
            providerTag: TagModel(name, tint: .secondary),
            dateText: item.updatedAt.formatted(date: .abbreviated, time: .shortened),
            folderPath: item.cwd,
            folderDisplayPath: item.cwd.abbreviatingHome,
            branchTag: item.gitBranch.map { TagModel($0, tint: .blue, systemImage: "arrow.triangle.branch") },
            statusTags: item.folderExists ? [] : [TagModel("folder missing", tint: .red, systemImage: "folder.badge.questionmark")],
            lastPrompt: item.lastPrompt.flatMap { $0 == item.title ? nil : $0 },
            resumeCommand: item.resumeCommand,
            terminalCommand: item.terminalCommand,
            terminalTitle: "Resumed \(name) session",
            canResume: item.folderExists && isOpen == false,
            resumeHint: resumeHint(for: item, isOpen: isOpen),
            canShowFolder: item.folderExists,
            isFavorite: isFavorite,
            favoriteIcon: isFavorite ? "star.fill" : "star",
            favoriteTint: isFavorite ? .yellow : .secondary,
            favoriteHint: isFavorite ? "Remove from favorites" : "Add to favorites: the session stays at the top of the list",
            activityBadge: AIActivityBadgeMapper.badge(for: activity)
        )
    }

    static func title(for provider: AIProvider) -> String {
        switch provider {
        case .copilot: "Copilot"
        case .claude: "Claude"
        }
    }

    static func toolTitle(for provider: AIProvider) -> String {
        switch provider {
        case .copilot: "Copilot CLI"
        case .claude: "Claude Code"
        }
    }

    private static func resumeHint(for item: AISession, isOpen: Bool) -> String {
        guard item.folderExists else { return "The folder of this session no longer exists" }
        guard isOpen == false else { return AIActivityBadgeMapper.openHint }
        return "Open the terminal in \(item.folderName) and run \(item.provider.executable) --resume"
    }

    private static func icon(for provider: AIProvider) -> String {
        switch provider {
        case .copilot: "chevron.left.forwardslash.chevron.right"
        case .claude: "sparkles"
        }
    }
}
