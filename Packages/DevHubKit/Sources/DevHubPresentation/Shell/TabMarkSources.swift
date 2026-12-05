import DevHubDomain
import DevHubUI

struct TabMarkSources: Equatable {
    var reviewCount: Int
    var isBuildRunning: Bool
    var isLogStreamRunning: Bool
    var contextChangedFiles: Int = 0
}
