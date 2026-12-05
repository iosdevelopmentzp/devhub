import Foundation
import DevHubDomain
import DevHubUI

enum ClipboardText {
    static let offTitle = "Clipboard history is off"
    static let offDescription = """
        DevHub keeps the texts and images that you copy, so you can copy them again with one click. \
        It never keeps a copy that a password manager marks as secret, a copy from an app on the ignore list \
        (Passwords and Keychain Access at the start), or a text that looks like a token, a key or a password. \
        DevHub cannot see whether a screenshot shows a secret.

        The history is kept for 7 days in the DevHub folder in Application Support. The files are not encrypted: \
        other apps of your account can read these files. Nothing leaves this Mac.
        """
    static let turnOn = "Turn On"
    static let emptyTitle = "Nothing copied yet"
    static let emptyDescription = "Copy a text or an image in any app. It shows here."
    static let copied = "Copied"
    static let copyFailed = "Cannot copy the clipboard item"
    static let readFailed = "Cannot read the clipboard history"
    static let saveFailed = "Cannot save the clipboard history"
    static let screenshotNote = "DevHub cannot see whether a screenshot shows a secret."

    static func status(isRecording: Bool) -> TagModel {
        isRecording
            ? TagModel("Recording", tint: .green, systemImage: "record.circle", hint: "DevHub keeps what you copy. Click to pause.")
            : TagModel("Paused", tint: .orange, systemImage: "pause.circle", hint: "Nothing is recorded. Click to record again.")
    }

    static func count(shown: Int, total: Int) -> String {
        let all = CountText.count(total, "item")
        return shown == total ? all : "\(shown) of \(all)"
    }

    static func keep(days: Int) -> String {
        CountText.count(days, "day")
    }

    static func storage(_ storage: ClipboardStorage) -> String {
        guard storage.isMemoryOnly == false else {
            return "Texts stay in memory and images in a temporary folder. Pinned items are saved."
        }
        return "Kept for \(keep(days: storage.keepDays)) in Application Support, not encrypted. Other apps of your account can read these files."
    }

    static func clearTitle(count: Int) -> String {
        "Remove \(CountText.count(count, "item")) that \(count == 1 ? "is" : "are") not pinned?"
    }

    static func skipped(_ counts: [ClipboardSkipReason: Int]) -> String? {
        var parts: [String] = []
        if let secret = counts[.secret], secret > 0 {
            parts.append(secret == 1 ? "1 copy was skipped because it looked like a secret." : "\(secret) copies were skipped because they looked like secrets.")
        }
        if let large = counts[.tooLarge], large > 0 {
            parts.append(large == 1 ? "1 copy was too large." : "\(large) copies were too large.")
        }
        if let unreadable = counts[.unreadable], unreadable > 0 {
            parts.append(unreadable == 1 ? "1 image could not be read." : "\(unreadable) images could not be read.")
        }
        return parts.isEmpty ? nil : parts.joined(separator: " ")
    }

    static let ignoreNote = "Copies from these apps are not recorded. Choose one to record it again."

    static func deleteTitle(name: String?) -> String {
        guard let name else { return "Delete this pinned item?" }
        return "Delete the pinned item “\(name)”?"
    }
}
