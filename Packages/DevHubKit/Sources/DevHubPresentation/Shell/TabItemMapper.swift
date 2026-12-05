import DevHubDomain
import DevHubUI

enum TabItemMapper {
    static let customIcon = "square.grid.2x2"

    static func items(in placement: TabPlacement, layout: TabLayout, customTabs: [TabConfig], words: CodeHostWords) -> [TabItem] {
        layout.tabs(in: placement, customTabs: customTabs).map { item(for: $0, customTabs: customTabs, words: words) }
    }

    static func allItems(layout: TabLayout, customTabs: [TabConfig], words: CodeHostWords) -> [TabItem] {
        items(in: .bar, layout: layout, customTabs: customTabs, words: words) + items(in: .utils, layout: layout, customTabs: customTabs, words: words)
    }

    static func item(for selection: TabID, customTabs: [TabConfig], words: CodeHostWords) -> TabItem {
        switch selection {
        case .feature(let id):
            return item(for: FeatureRegistry.feature(id), words: words)
        case .utility(let id):
            return TabItem(id: .utility(id), title: id.title, systemImage: id.systemImage, searchPrompt: id.searchPrompt)
        case .custom(let id):
            guard let tab = customTabs.first(where: { $0.id == id }) else {
                return item(for: FeatureRegistry.feature(FeatureRegistry.defaultFeatureID), words: words)
            }
            return item(for: tab)
        }
    }

    static func item(for tab: TabConfig) -> TabItem {
        TabItem(
            id: .custom(tab.id),
            title: tab.title,
            systemImage: tab.icon ?? customIcon,
            searchPrompt: tab.searchPrompt ?? "Filter \(tab.title)"
        )
    }

    static func mark(for id: TabID, sources: TabMarkSources, words: CodeHostWords) -> TabMark? {
        switch id {
        case .feature(.pullRequests):
            guard sources.reviewCount > 0 else { return nil }
            return TabMark(
                kind: .count(sources.reviewCount),
                tint: .blue,
                hint: "\(CountText.count(sources.reviewCount, words.request)) \(sources.reviewCount == 1 ? "waits" : "wait") for your review"
            )
        case .feature(.git):
            guard sources.contextChangedFiles > 0 else { return nil }
            return TabMark(kind: .dot, tint: .blue, hint: "\(CountText.count(sources.contextChangedFiles, "changed file")) in the active checkout")
        case .feature(.simulators):
            guard sources.isBuildRunning else { return nil }
            return TabMark(kind: .pulse, tint: .blue, hint: "A build runs")
        case .feature(.logs):
            guard sources.isLogStreamRunning else { return nil }
            return TabMark(kind: .dot, tint: .green, hint: "A log stream runs")
        case .feature(.ai):
            return aiMark(working: sources.aiWorkingCount, waiting: sources.aiWaitingCount)
        default:
            return nil
        }
    }

    static func hint(title: String, shortcutIndex: Int, mark: TabMark?, detail: String) -> String {
        let name = shortcutIndex <= 9 ? "\(title) (⌘\(shortcutIndex))" : title
        return [name, mark?.hint, detail].compactMap { $0 }.joined(separator: ". ")
    }

    private static func aiMark(working: Int, waiting: Int) -> TabMark? {
        if waiting > 0 {
            return TabMark(kind: .dot, tint: .orange, hint: "\(CountText.count(waiting, "AI session")) \(waiting == 1 ? "waits" : "wait") for you")
        }
        guard working > 0 else { return nil }
        return TabMark(kind: .pulse, tint: .blue, hint: "\(CountText.count(working, "AI session")) \(working == 1 ? "works" : "work")")
    }

    private static func item(for feature: Feature, words: CodeHostWords) -> TabItem {
        TabItem(id: .feature(feature.id), title: feature.title(words), systemImage: feature.systemImage, searchPrompt: feature.searchPrompt(words))
    }
}
