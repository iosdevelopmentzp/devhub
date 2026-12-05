import DevHubDomain
import DevHubUI
import Foundation
import Testing
@testable import DevHubPresentation

@Suite struct ClipboardTextTests {
    @Test(arguments: [
        ([ClipboardSkipReason: Int](), nil),
        ([.marked: 4, .ignoredApp: 2, .empty: 1], nil),
        ([.secret: 1], "1 copy was skipped because it looked like a secret."),
        ([.secret: 3, .tooLarge: 2], "3 copies were skipped because they looked like secrets. 2 copies were too large."),
        ([.tooLarge: 1, .unreadable: 2], "1 copy was too large. 2 images could not be read."),
    ] as [([ClipboardSkipReason: Int], String?)])
    func theSkipNoticeNamesSecretsSizeAndBrokenImages(counts: [ClipboardSkipReason: Int], expected: String?) {
        #expect(ClipboardText.skipped(counts) == expected)
    }

    @Test func theStatusBadgeIsTheSwitch() {
        #expect(ClipboardText.status(isRecording: true).text == "Recording")
        #expect(ClipboardText.status(isRecording: true).tint == .green)
        #expect(ClipboardText.status(isRecording: false).text == "Paused")
        #expect(ClipboardText.status(isRecording: false).tint == .orange)
    }

    @Test func countsAndTitles() {
        #expect(ClipboardText.count(shown: 4, total: 4) == "4 items")
        #expect(ClipboardText.count(shown: 1, total: 4) == "1 of 4 items")
        #expect(ClipboardText.keep(days: 1) == "1 day")
        #expect(ClipboardText.keep(days: 30) == "30 days")
        #expect(ClipboardText.clearTitle(count: 1) == "Remove 1 item that is not pinned?")
        #expect(ClipboardText.clearTitle(count: 12) == "Remove 12 items that are not pinned?")
        #expect(ClipboardText.deleteTitle(name: nil) == "Delete this pinned item?")
        #expect(ClipboardText.deleteTitle(name: "Logo") == "Delete the pinned item “Logo”?")
    }

    @Test func theExplanationSaysWhatIsNeverKeptAndWhere() {
        #expect(ClipboardText.offDescription.contains("password manager"))
        #expect(ClipboardText.offDescription.contains("DevHub cannot see whether a screenshot shows a secret."))
        #expect(ClipboardText.offDescription.contains("other apps of your account can read these files"))
        #expect(ClipboardText.storage(.standard).contains("7 days"))
        #expect(ClipboardText.storage(ClipboardStorage(keepDays: 7, isMemoryOnly: true)).contains("memory"))
    }
}
