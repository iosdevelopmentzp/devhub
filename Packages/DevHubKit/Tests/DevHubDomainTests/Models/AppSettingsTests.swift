import Foundation
import Testing
@testable import DevHubDomain

@Suite struct AppSettingsTests {
    @Test func oldSettingsWithoutNewKeysKeepTheirValues() throws {
        let old = Data(#"{"showDockIcon":true,"showUsageStrip":false,"showUsageInMenuBar":false,"globalShortcut":"optionCommandD","scriptsFolder":"~/s","editor":"Cursor","terminal":"iTerm"}"#.utf8)

        let settings = try JSONDecoder().decode(AppSettings.self, from: old)

        #expect(settings.showDockIcon)
        #expect(settings.showUsageStrip == false)
        #expect(settings.showUsageInMenuBar == false)
        #expect(settings.showReviewCountInMenuBar)
        #expect(settings.reviewReminderHours == 4)
        #expect(settings.showCIStateInMenuBar)
        #expect(settings.remembersReviews)
        #expect(settings.aiTextProvider == .claude)
        #expect(settings.scriptsFolder == "~/s")
        #expect(settings.editor == "Cursor")
        #expect(settings.terminal == "iTerm")
        #expect(settings.ticketURLTemplate == "")
        #expect(settings.autoFetchMinutes == 0)
        #expect(settings.windowMode == .panel)
        #expect(settings.usageProviders == .all)
        #expect(settings.mutedNotifications.isEmpty)
        #expect(settings.notificationEmoji)
        #expect(settings.diffFontSize == DiffFontSizePolicy.standard)
        #expect(settings.aiTextFullContext.isEmpty)
        #expect(settings.tracksAISessions)
        #expect(settings.showsWaitingAIInMenuBar)
        #expect(settings.keepsAwakeDuringBuilds)
        #expect(settings.keepsAwakeDuringTests)
        #expect(settings.keepsAwakeWhileAIWorks)
        for place in AITextPlace.allCases {
            #expect(settings.usesFullContext(place) == AITextCommandPolicy.usesFullContextByDefault(place))
        }
    }

    @Test func theFullContextChoiceIsKeptPerPlace() throws {
        let data = Data(#"{"aiTextFullContext":{"explain":true,"commitMessage":false,"unknown":true}}"#.utf8)

        var settings = try JSONDecoder().decode(AppSettings.self, from: data)

        #expect(settings.aiTextFullContext == [.explain: true, .commitMessage: false])
        #expect(settings.usesFullContext(.explain))
        #expect(settings.usesFullContext(.commitMessage) == false)
        #expect(settings.usesFullContext(.newRequest) == AITextCommandPolicy.usesFullContextByDefault(.newRequest))

        settings.setFullContext(.newRequest, true)

        #expect(settings.usesFullContext(.newRequest))
        #expect(try JSONDecoder().decode(AppSettings.self, from: JSONEncoder().encode(settings)) == settings)
    }

    @Test func aBrokenFullContextValueFallsBackToTheDefaults() throws {
        let settings = try JSONDecoder().decode(AppSettings.self, from: Data(#"{"aiTextFullContext":["explain"],"editor":"Cursor"}"#.utf8))

        #expect(settings.aiTextFullContext.isEmpty)
        #expect(settings.editor == "Cursor")
    }

    @Test func aSavedDiffFontSizeIsKeptInsideTheRange() throws {
        let saved = try JSONDecoder().decode(AppSettings.self, from: Data(#"{"diffFontSize":14}"#.utf8))
        let tooLarge = try JSONDecoder().decode(AppSettings.self, from: Data(#"{"diffFontSize":99}"#.utf8))

        #expect(saved.diffFontSize == 14)
        #expect(tooLarge.diffFontSize == DiffFontSizePolicy.range.upperBound)
    }

    @Test func mutedNotificationKindsAreKeptAndUnknownOnesIgnored() throws {
        let data = Data(#"{"mutedNotifications":["requestComments","scripts"]}"#.utf8)
        let broken = Data(#"{"mutedNotifications":["requestComments","unknown"]}"#.utf8)

        var settings = try JSONDecoder().decode(AppSettings.self, from: data)
        let fallback = try JSONDecoder().decode(AppSettings.self, from: broken)

        #expect(settings.mutedNotifications == [.requestComments, .scripts])
        #expect(settings.notifies(.requestComments) == false)
        #expect(settings.notifies(.build))
        #expect(fallback.mutedNotifications.isEmpty)

        settings.setNotifies(.requestComments, true)
        settings.setNotifies(.build, false)

        #expect(settings.mutedNotifications == [.scripts, .build])
    }

    @Test func theTicketTemplateIsKept() throws {
        let data = Data(#"{"ticketURLTemplate":"https://jira.example.com/browse/{key}"}"#.utf8)

        let settings = try JSONDecoder().decode(AppSettings.self, from: data)

        #expect(settings.ticketURLTemplate == "https://jira.example.com/browse/{key}")
        #expect(settings.editor == "Xcode")
    }

    @Test func settingsRoundTrip() throws {
        let settings = AppSettings(showDockIcon: true, usageProviders: .copilot, showReviewCountInMenuBar: false, reviewReminderHours: 8, editor: "Cursor", autoFetchMinutes: 15, windowMode: .window, tracksAISessions: false, showsWaitingAIInMenuBar: false)

        let decoded = try JSONDecoder().decode(AppSettings.self, from: JSONEncoder().encode(settings))

        #expect(decoded == settings)
    }

    @Test func anUnknownWindowModeFallsBackToThePanel() throws {
        let data = Data(#"{"windowMode":"floating","editor":"Cursor"}"#.utf8)

        let settings = try JSONDecoder().decode(AppSettings.self, from: data)

        #expect(settings.windowMode == .panel)
        #expect(settings.editor == "Cursor")
    }

    @Test func anUnknownUsageProviderChoiceFallsBackToAll() throws {
        let data = Data(#"{"usageProviders":"gemini"}"#.utf8)

        let settings = try JSONDecoder().decode(AppSettings.self, from: data)

        #expect(settings.usageProviders == .all)
    }
}
