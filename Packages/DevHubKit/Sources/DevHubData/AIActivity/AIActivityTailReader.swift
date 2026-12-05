import Foundation
import DevHubDomain

struct AIActivityTailReader {
    struct Chunk: Equatable {
        let lines: [Data]
        let restarted: Bool
    }

    static let window: UInt64 = 512 * 1024

    private(set) var offset: UInt64 = 0
    private(set) var stamp: AIActivityFileStamp?

    mutating func read(_ url: URL) -> Chunk? {
        guard let current = AIActivityFileStamp.of(url) else {
            stamp = nil
            offset = 0
            return nil
        }
        guard current != stamp else { return nil }
        let isFresh = stamp == nil || stamp?.inode != current.inode || current.size < offset || current.size - offset > Self.window
        let start = isFresh ? current.size - min(current.size, Self.window) : offset
        stamp = current
        guard let data = Self.bytes(of: url, from: start, to: current.size) else {
            offset = current.size
            return Chunk(lines: [], restarted: isFresh)
        }
        guard let last = data.lastIndex(of: 0x0A) else {
            offset = start
            stamp = isFresh ? nil : current
            return isFresh ? nil : Chunk(lines: [], restarted: false)
        }
        var body = data[data.startIndex..<last]
        if isFresh, start > 0 {
            guard let first = body.firstIndex(of: 0x0A) else {
                offset = start + UInt64(last - data.startIndex) + 1
                return Chunk(lines: [], restarted: true)
            }
            body = body[body.index(after: first)...]
        }
        offset = start + UInt64(last - data.startIndex) + 1
        let lines = body.split(separator: 0x0A, omittingEmptySubsequences: true).map { Data($0) }
        return Chunk(lines: lines, restarted: isFresh)
    }

    private static func bytes(of url: URL, from start: UInt64, to end: UInt64) -> Data? {
        guard end > start, let handle = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? handle.close() }
        do {
            try handle.seek(toOffset: start)
            return try handle.read(upToCount: Int(end - start))
        } catch {
            return nil
        }
    }
}
