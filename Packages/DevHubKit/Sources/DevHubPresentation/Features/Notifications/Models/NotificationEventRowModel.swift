import Foundation
import DevHubDomain
import DevHubUI

struct NotificationEventRowModel: Identifiable, Equatable {
    let id: UUID
    var icon: String
    var iconTint: Tint
    var iconHint: String
    var title: String
    var detail: String
    var dateText: String
    var placeText: String?
    var target: ActivityTarget?
    var openHint: String?

    static let preview = NotificationEventRowModel(
        id: UUID(),
        icon: "hammer",
        iconTint: .green,
        iconHint: "Builds · succeeded",
        title: "Built ExampleApp",
        detail: "Debug · example-app",
        dateText: "2 min. ago",
        placeText: "Build",
        target: .build,
        openHint: "Open the run bar in the Simulators tab"
    )
}
