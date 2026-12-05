import Foundation
import Testing
@testable import DevHubDomain

@Suite struct ClipboardSettingsTests {
    @Test func theHistoryIsOffAtFirst() {
        #expect(ClipboardSettings.initial.wasTurnedOn == false)
        #expect(ClipboardSettings.initial.recordsNow == false)
        #expect(ClipboardSettings.initial.storage == ClipboardStorage(keepDays: 7, isMemoryOnly: false))
        #expect(ClipboardStorage.keepDayChoices == [1, 7, 30])
    }

    @Test func theIgnoreListStartsWithThePasswordApps() {
        #expect(ClipboardSettings.initial.ignoredAppIDs == ["com.apple.Passwords", "com.apple.keychainaccess"])
    }

    @Test func itRecordsOnlyWhenTurnedOnAndNotPaused() {
        var settings = ClipboardSettings.initial
        settings.isRecording = true
        #expect(settings.recordsNow == false)

        settings.wasTurnedOn = true
        #expect(settings.recordsNow)

        settings.isRecording = false
        #expect(settings.recordsNow == false)
    }

    @Test func theLimitsFollowTheOwnerDecisions() {
        let limits = ClipboardLimits.standard

        #expect(limits.maxBytes(for: .text) == 100_000)
        #expect(limits.maxCount(for: .text) == 200)
        #expect(limits.maxBytes(for: .image) == 10_000_000)
        #expect(limits.maxCount(for: .image) == 50)
    }

    @Test func theSettingsSurviveACodingRoundTrip() throws {
        var settings = ClipboardSettings.initial
        settings.wasTurnedOn = true
        settings.storage = ClipboardStorage(keepDays: 30, isMemoryOnly: true)

        let decoded = try JSONDecoder().decode(ClipboardSettings.self, from: JSONEncoder().encode(settings))

        #expect(decoded == settings)
    }
}
