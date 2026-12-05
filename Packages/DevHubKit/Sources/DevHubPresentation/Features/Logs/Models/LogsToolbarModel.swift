import Foundation
import DevHubDomain
import DevHubUI

struct LogsToolbarModel: Equatable {
    struct LevelOption: Identifiable, Equatable {
        let id: AppLogLine.Level
        var title: String
    }

    var levelOptions: [LevelOption]
    var levelTitle: String
    var isPaused: Bool
    var pauseHint: String
    var pendingText: String?
    var canCopy: Bool
    var copyLabel: String
    var canClear: Bool
    var lineCountText: String
    var droppedText: String?
}
