import DevHubDomain
import DevHubUI

struct TabMarkSources: Equatable {
    var reviewCount: Int
    var isBuildRunning: Bool
    var isLogStreamRunning: Bool
    var contextChangedFiles: Int = 0
    var aiWorkingCount: Int = 0
    var aiWaitingCount: Int = 0
}
