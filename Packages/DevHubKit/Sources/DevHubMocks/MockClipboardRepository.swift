import Foundation
import DevHubDomain

struct MockClipboardRepository: ClipboardRepository {
    func captures(ignoring appIDs: Set<String>) -> AsyncStream<ClipboardCapture> {
        AsyncStream { $0.finish() }
    }

    func writeText(_ text: String) async throws {}

    func writeImage(at url: URL) async throws {}

    func runningApps() async -> [ClipboardSourceApp] {
        MockData.clipboardItems.compactMap(\.sourceApp).reduce(into: []) { apps, app in
            if apps.contains(app) == false {
                apps.append(app)
            }
        }
    }
}
