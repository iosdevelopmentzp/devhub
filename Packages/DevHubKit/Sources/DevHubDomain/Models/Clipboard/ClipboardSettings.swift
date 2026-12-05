import Foundation

package struct ClipboardSettings: Hashable, Codable, Sendable {
    package var wasTurnedOn: Bool
    package var isRecording: Bool
    package var storage: ClipboardStorage
    package var ignoredApps: [ClipboardSourceApp]

    package init(wasTurnedOn: Bool, isRecording: Bool, storage: ClipboardStorage, ignoredApps: [ClipboardSourceApp]) {
        self.wasTurnedOn = wasTurnedOn
        self.isRecording = isRecording
        self.storage = storage
        self.ignoredApps = ignoredApps
    }

    package static let initial = ClipboardSettings(
        wasTurnedOn: false,
        isRecording: false,
        storage: .standard,
        ignoredApps: [
            ClipboardSourceApp(bundleID: "com.apple.Passwords", name: "Passwords"),
            ClipboardSourceApp(bundleID: "com.apple.keychainaccess", name: "Keychain Access"),
        ]
    )

    package var ignoredAppIDs: Set<String> {
        Set(ignoredApps.map(\.bundleID))
    }

    package var recordsNow: Bool {
        wasTurnedOn && isRecording
    }
}
