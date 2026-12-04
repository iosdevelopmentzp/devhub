import Foundation

struct DiskCleanupResult: Equatable {
    var freed: Int64
    var cleanedCount: Int
    var failedCount: Int
}
