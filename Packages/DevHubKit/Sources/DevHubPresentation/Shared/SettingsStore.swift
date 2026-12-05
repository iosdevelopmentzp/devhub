import AppKit
import Observation
import ServiceManagement
import DevHubDomain
import DevHubUI

@MainActor
@Observable
package final class SettingsStore {
    package var values: AppSettings {
        didSet {
            guard values != oldValue else { return }
            store.encode(values, forKey: PreferenceKeys.settings)
            if values.showDockIcon != oldValue.showDockIcon {
                applyDockIcon()
            }
            if values.windowMode != oldValue.windowMode {
                applyDockIcon()
                onWindowModeChange?(values.windowMode)
            }
            if values.globalShortcut != oldValue.globalShortcut {
                onShortcutChange?(values.globalShortcut)
            }
            if values.usageProviders != oldValue.usageProviders {
                onUsageProvidersChange?(values.usageProviders)
            }
            if values.tracksAISessions != oldValue.tracksAISessions {
                onTracksAISessionsChange?(values.tracksAISessions)
            }
        }
    }
    private(set) var launchesAtLogin = SMAppService.mainApp.status == .enabled
    private(set) var loginItemError: String?

    @ObservationIgnored package var onShortcutChange: ((GlobalShortcut) -> Void)?
    @ObservationIgnored var onWindowModeChange: ((WindowMode) -> Void)?
    @ObservationIgnored var onUsageProvidersChange: ((UsageProviders) -> Void)?
    @ObservationIgnored var onTracksAISessionsChange: ((Bool) -> Void)?
    @ObservationIgnored private let store: any KeyValueStore

    init(values: AppSettings, store: any KeyValueStore) {
        self.values = values
        self.store = store
    }

    package func applyDockIcon() {
        NSApp.setActivationPolicy(showsDockIcon ? .regular : .accessory)
    }

    var showsDockIcon: Bool {
        values.windowMode == .window || values.showDockIcon
    }

    func changeDiffFontSize(by step: Int) {
        values.diffFontSize = DiffFontSizePolicy.changed(values.diffFontSize, by: step)
    }

    func resetDiffFontSize() {
        values.diffFontSize = DiffFontSizePolicy.standard
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            loginItemError = nil
        } catch {
            loginItemError = error.localizedDescription
        }
        launchesAtLogin = SMAppService.mainApp.status == .enabled
        if enabled, SMAppService.mainApp.status == .requiresApproval {
            loginItemError = "macOS needs your approval: System Settings → General → Login Items."
            SMAppService.openSystemSettingsLoginItems()
        }
    }
}
