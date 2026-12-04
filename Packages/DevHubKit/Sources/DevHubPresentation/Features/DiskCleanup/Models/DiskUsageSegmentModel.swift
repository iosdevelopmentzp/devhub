import Foundation
import DevHubUI

struct DiskUsageSegmentModel: Identifiable, Equatable {
    let id: String
    var title: String
    var valueText: String
    var fraction: Double
    var tint: Tint
}
