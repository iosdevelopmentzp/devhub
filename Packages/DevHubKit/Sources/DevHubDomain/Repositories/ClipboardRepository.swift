import Foundation

package protocol ClipboardRepository: Sendable {
    func captures(ignoring appIDs: Set<String>) -> AsyncStream<ClipboardCapture>
    func writeText(_ text: String) async throws
    func writeImage(at url: URL) async throws
    func runningApps() async -> [ClipboardSourceApp]
}
