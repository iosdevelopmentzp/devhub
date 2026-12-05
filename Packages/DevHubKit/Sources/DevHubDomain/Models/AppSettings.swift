import Foundation

package struct AppSettings: Hashable, Codable, Sendable {
    package var showDockIcon = false
    package var showUsageStrip = true
    package var showUsageInMenuBar = true
    package var usageProviders = UsageProviders.all
    package var showReviewCountInMenuBar = true
    package var showCIStateInMenuBar = true
    package var reviewReminderHours = 4
    package var remembersReviews = true
    package var aiTextProvider = AIProvider.claude
    package var aiTextFullContext: [AITextPlace: Bool] = [:]
    package var globalShortcut = GlobalShortcut.optionCommandD
    package var scriptsFolder = "~/.devhub/scripts"
    package var editor = "Xcode"
    package var terminal = TerminalCommandPolicy.defaultApp
    package var ticketURLTemplate = ""
    package var autoFetchMinutes = 0
    package var notifyWhenPanelClosed = true
    package var mutedNotifications: Set<NotificationKind> = []
    package var notificationEmoji = true
    package var windowMode = WindowMode.panel
    package var diffFontSize = DiffFontSizePolicy.standard
    package var diffSyntaxColors = true
    package var tracksAISessions = true
    package var keepsAwakeDuringBuilds = true
    package var keepsAwakeDuringTests = true
    package var keepsAwakeWhileAIWorks = true
    package var showsWaitingAIInMenuBar = true

    package init(
        showDockIcon: Bool = false,
        showUsageStrip: Bool = true,
        showUsageInMenuBar: Bool = true,
        usageProviders: UsageProviders = UsageProviders.all,
        showReviewCountInMenuBar: Bool = true,
        showCIStateInMenuBar: Bool = true,
        reviewReminderHours: Int = 4,
        remembersReviews: Bool = true,
        aiTextProvider: AIProvider = AIProvider.claude,
        aiTextFullContext: [AITextPlace: Bool] = [:],
        globalShortcut: GlobalShortcut = GlobalShortcut.optionCommandD,
        scriptsFolder: String = "~/.devhub/scripts",
        editor: String = "Xcode",
        terminal: String = TerminalCommandPolicy.defaultApp,
        ticketURLTemplate: String = "",
        autoFetchMinutes: Int = 0,
        notifyWhenPanelClosed: Bool = true,
        mutedNotifications: Set<NotificationKind> = [],
        notificationEmoji: Bool = true,
        windowMode: WindowMode = WindowMode.panel,
        diffFontSize: Int = DiffFontSizePolicy.standard,
        diffSyntaxColors: Bool = true,
        tracksAISessions: Bool = true,
        keepsAwakeDuringBuilds: Bool = true,
        keepsAwakeDuringTests: Bool = true,
        keepsAwakeWhileAIWorks: Bool = true,
        showsWaitingAIInMenuBar: Bool = true
    ) {
        self.showDockIcon = showDockIcon
        self.showUsageStrip = showUsageStrip
        self.showUsageInMenuBar = showUsageInMenuBar
        self.usageProviders = usageProviders
        self.showReviewCountInMenuBar = showReviewCountInMenuBar
        self.showCIStateInMenuBar = showCIStateInMenuBar
        self.reviewReminderHours = reviewReminderHours
        self.remembersReviews = remembersReviews
        self.aiTextProvider = aiTextProvider
        self.aiTextFullContext = aiTextFullContext
        self.globalShortcut = globalShortcut
        self.scriptsFolder = scriptsFolder
        self.editor = editor
        self.terminal = terminal
        self.ticketURLTemplate = ticketURLTemplate
        self.autoFetchMinutes = autoFetchMinutes
        self.notifyWhenPanelClosed = notifyWhenPanelClosed
        self.mutedNotifications = mutedNotifications
        self.notificationEmoji = notificationEmoji
        self.windowMode = windowMode
        self.diffFontSize = diffFontSize
        self.diffSyntaxColors = diffSyntaxColors
        self.tracksAISessions = tracksAISessions
        self.keepsAwakeDuringBuilds = keepsAwakeDuringBuilds
        self.keepsAwakeDuringTests = keepsAwakeDuringTests
        self.keepsAwakeWhileAIWorks = keepsAwakeWhileAIWorks
        self.showsWaitingAIInMenuBar = showsWaitingAIInMenuBar
    }
}

extension AppSettings {
    package init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let defaults = AppSettings()
        self.init(
            showDockIcon: try container.decodeIfPresent(Bool.self, forKey: .showDockIcon) ?? defaults.showDockIcon,
            showUsageStrip: try container.decodeIfPresent(Bool.self, forKey: .showUsageStrip) ?? defaults.showUsageStrip,
            showUsageInMenuBar: try container.decodeIfPresent(Bool.self, forKey: .showUsageInMenuBar) ?? defaults.showUsageInMenuBar,
            usageProviders: (try? container.decodeIfPresent(UsageProviders.self, forKey: .usageProviders)) ?? defaults.usageProviders,
            showReviewCountInMenuBar: try container.decodeIfPresent(Bool.self, forKey: .showReviewCountInMenuBar) ?? defaults.showReviewCountInMenuBar,
            showCIStateInMenuBar: try container.decodeIfPresent(Bool.self, forKey: .showCIStateInMenuBar) ?? defaults.showCIStateInMenuBar,
            reviewReminderHours: try container.decodeIfPresent(Int.self, forKey: .reviewReminderHours) ?? defaults.reviewReminderHours,
            remembersReviews: try container.decodeIfPresent(Bool.self, forKey: .remembersReviews) ?? defaults.remembersReviews,
            aiTextProvider: (try? container.decodeIfPresent(AIProvider.self, forKey: .aiTextProvider)) ?? defaults.aiTextProvider,
            aiTextFullContext: Self.fullContext((try? container.decodeIfPresent([String: Bool].self, forKey: .aiTextFullContext)) ?? nil) ?? defaults.aiTextFullContext,
            globalShortcut: try container.decodeIfPresent(GlobalShortcut.self, forKey: .globalShortcut) ?? defaults.globalShortcut,
            scriptsFolder: try container.decodeIfPresent(String.self, forKey: .scriptsFolder) ?? defaults.scriptsFolder,
            editor: try container.decodeIfPresent(String.self, forKey: .editor) ?? defaults.editor,
            terminal: try container.decodeIfPresent(String.self, forKey: .terminal) ?? defaults.terminal,
            ticketURLTemplate: try container.decodeIfPresent(String.self, forKey: .ticketURLTemplate) ?? defaults.ticketURLTemplate,
            autoFetchMinutes: try container.decodeIfPresent(Int.self, forKey: .autoFetchMinutes) ?? defaults.autoFetchMinutes,
            notifyWhenPanelClosed: try container.decodeIfPresent(Bool.self, forKey: .notifyWhenPanelClosed) ?? defaults.notifyWhenPanelClosed,
            mutedNotifications: (try? container.decodeIfPresent(Set<NotificationKind>.self, forKey: .mutedNotifications)) ?? defaults.mutedNotifications,
            notificationEmoji: try container.decodeIfPresent(Bool.self, forKey: .notificationEmoji) ?? defaults.notificationEmoji,
            windowMode: (try? container.decodeIfPresent(WindowMode.self, forKey: .windowMode)) ?? defaults.windowMode,
            diffFontSize: DiffFontSizePolicy.clamped((try? container.decodeIfPresent(Int.self, forKey: .diffFontSize)) ?? defaults.diffFontSize),
            diffSyntaxColors: try container.decodeIfPresent(Bool.self, forKey: .diffSyntaxColors) ?? defaults.diffSyntaxColors,
            tracksAISessions: try container.decodeIfPresent(Bool.self, forKey: .tracksAISessions) ?? defaults.tracksAISessions,
            keepsAwakeDuringBuilds: try container.decodeIfPresent(Bool.self, forKey: .keepsAwakeDuringBuilds) ?? defaults.keepsAwakeDuringBuilds,
            keepsAwakeDuringTests: try container.decodeIfPresent(Bool.self, forKey: .keepsAwakeDuringTests) ?? defaults.keepsAwakeDuringTests,
            keepsAwakeWhileAIWorks: try container.decodeIfPresent(Bool.self, forKey: .keepsAwakeWhileAIWorks) ?? defaults.keepsAwakeWhileAIWorks,
            showsWaitingAIInMenuBar: try container.decodeIfPresent(Bool.self, forKey: .showsWaitingAIInMenuBar) ?? defaults.showsWaitingAIInMenuBar
        )
    }

    private static func fullContext(_ saved: [String: Bool]?) -> [AITextPlace: Bool]? {
        guard let saved else { return nil }
        return Dictionary(uniqueKeysWithValues: saved.compactMap { key, value in AITextPlace(rawValue: key).map { ($0, value) } })
    }
}

extension AppSettings {
    package func usesFullContext(_ place: AITextPlace) -> Bool {
        aiTextFullContext[place] ?? AITextCommandPolicy.usesFullContextByDefault(place)
    }

    package mutating func setFullContext(_ place: AITextPlace, _ enabled: Bool) {
        aiTextFullContext[place] = enabled
    }

    package func notifies(_ kind: NotificationKind) -> Bool {
        mutedNotifications.contains(kind) == false
    }

    package mutating func setNotifies(_ kind: NotificationKind, _ enabled: Bool) {
        if enabled {
            mutedNotifications.remove(kind)
        } else {
            mutedNotifications.insert(kind)
        }
    }
}
