import Foundation

package enum AISessionRetentionPolicy {
    package static let byteLimit: Int64 = 500 * 1024 * 1024

    package static func foldersToRemove(_ folders: [AISessionFolder], now: Date, keepDays: Int, byteLimit: Int64, keeping: Set<String>) -> [String] {
        let cutoff = now.addingTimeInterval(-Double(max(keepDays, 1)) * 86_400)
        var removed = Set(folders.filter { $0.createdAt < cutoff && keeping.contains($0.path) == false }.map(\.path))
        var remaining = folders.filter { removed.contains($0.path) == false }.sorted { $0.createdAt < $1.createdAt }
        var total = remaining.reduce(Int64(0)) { $0 + $1.bytes }
        while total > byteLimit, let index = remaining.firstIndex(where: { keeping.contains($0.path) == false }) {
            let folder = remaining.remove(at: index)
            removed.insert(folder.path)
            total -= folder.bytes
        }
        return folders.map(\.path).filter(removed.contains)
    }
}
