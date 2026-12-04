import Foundation

package struct DiskCleanupStatus: Hashable, Sendable {
    package var volume: DiskVolume?
    package var isXcodeRunning: Bool

    package init(volume: DiskVolume?, isXcodeRunning: Bool) {
        self.volume = volume
        self.isXcodeRunning = isXcodeRunning
    }
}
