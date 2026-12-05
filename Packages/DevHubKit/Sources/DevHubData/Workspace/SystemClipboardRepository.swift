import AppKit
import Foundation
import DevHubDomain

struct SystemClipboardRepository: ClipboardRepository {
    private let pasteboardName: NSPasteboard.Name
    private let screen: any ScreenStateRepository
    private let interval: TimeInterval
    private let limits: ClipboardLimits
    private let frontApp: @Sendable () -> ClipboardSourceApp?
    private let marks = ClipboardWriteMarks()

    init(
        pasteboardName: NSPasteboard.Name,
        screen: any ScreenStateRepository,
        interval: TimeInterval,
        limits: ClipboardLimits,
        frontApp: @escaping @Sendable () -> ClipboardSourceApp?
    ) {
        self.pasteboardName = pasteboardName
        self.screen = screen
        self.interval = interval
        self.limits = limits
        self.frontApp = frontApp
    }

    static let generalPasteboard = NSPasteboard.Name.general

    static func frontmostApp() -> ClipboardSourceApp? {
        NSWorkspace.shared.frontmostApplication.flatMap(sourceApp)
    }

    func captures(ignoring appIDs: Set<String>) -> AsyncStream<ClipboardCapture> {
        AsyncStream(bufferingPolicy: .bufferingNewest(8)) { continuation in
            let poller = ClipboardPoller(
                pasteboardName: pasteboardName,
                interval: interval,
                ignoring: appIDs,
                textLimit: limits.textBytes,
                frontApp: frontApp,
                marks: marks,
                continuation: continuation
            )
            let screenTask = Task { [screen] in
                for await state in screen.states() {
                    poller.setActive(state.allowsReads)
                }
            }
            poller.start()
            continuation.onTermination = { _ in
                screenTask.cancel()
                poller.stop()
            }
        }
    }

    @concurrent func writeText(_ text: String) async throws {
        let pasteboard = NSPasteboard(name: pasteboardName)
        marks.insert(pasteboard.changeCount + 1)
        pasteboard.clearContents()
        guard pasteboard.setString(text, forType: .string) else { throw ClipboardError.writeRefused }
    }

    @concurrent func writeImage(at url: URL) async throws {
        guard let data = try? Data(contentsOf: url) else { throw ClipboardError.imageMissing }
        let pasteboard = NSPasteboard(name: pasteboardName)
        marks.insert(pasteboard.changeCount + 1)
        pasteboard.clearContents()
        guard pasteboard.setData(data, forType: .png) else { throw ClipboardError.writeRefused }
    }

    @concurrent func runningApps() async -> [ClipboardSourceApp] {
        let apps = NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular }
            .compactMap(Self.sourceApp)
        var seen: Set<String> = []
        return apps
            .filter { seen.insert($0.bundleID).inserted }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    private static func sourceApp(_ app: NSRunningApplication) -> ClipboardSourceApp? {
        guard let bundleID = app.bundleIdentifier else { return nil }
        return ClipboardSourceApp(bundleID: bundleID, name: app.localizedName ?? bundleID)
    }
}
