import Foundation
import DevHubUI

struct ProjectDependencyFindingModel: Identifiable, Equatable {
    let id: String
    var title: String
    var reason: String
    var action: String
    var command: String?
    var systemImage: String
    var tint: Tint
    var dependencyID: String?

    static let preview = ProjectDependencyFindingModel(
        id: "0",
        title: "The installed pods do not match Podfile.lock",
        reason: "Pods/Manifest.lock differs from Podfile.lock. The build fails with \"The sandbox is not in sync with the Podfile.lock\".",
        action: "Run in the folder of the Podfile:",
        command: "pod install",
        systemImage: "exclamationmark.triangle.fill",
        tint: .orange,
        dependencyID: nil
    )
}
