import Foundation
import DevHubDomain

enum ProjectDependencyManagerFilter: Hashable, CaseIterable {
    case all
    case swiftPackages
    case cocoaPods

    func includes(_ manager: ProjectDependencyManager) -> Bool {
        switch self {
        case .all: true
        case .swiftPackages: manager == .swiftPackages
        case .cocoaPods: manager == .cocoaPods
        }
    }
}
