import Foundation

package enum ProjectDependencyManager: String, CaseIterable, Hashable, Sendable {
    case swiftPackages
    case cocoaPods
}
