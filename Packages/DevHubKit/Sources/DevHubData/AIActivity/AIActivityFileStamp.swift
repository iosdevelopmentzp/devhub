import Foundation
import DevHubDomain

struct AIActivityFileStamp: Hashable {
    let size: UInt64
    let modified: Date
    let inode: UInt64

    static func of(_ url: URL) -> AIActivityFileStamp? {
        var info = stat()
        guard stat(url.path, &info) == 0, (info.st_mode & S_IFMT) == S_IFREG else { return nil }
        let seconds = TimeInterval(info.st_mtimespec.tv_sec) + TimeInterval(info.st_mtimespec.tv_nsec) / 1_000_000_000
        return AIActivityFileStamp(size: UInt64(max(info.st_size, 0)), modified: Date(timeIntervalSince1970: seconds), inode: UInt64(info.st_ino))
    }
}
