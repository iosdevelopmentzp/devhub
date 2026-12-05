import Foundation

package struct ProjectDependencyResolvedFile: Hashable, Sendable {
    package var path: String
    package var format: Int
    package var pins: [ProjectDependencyPin]

    package init(path: String, format: Int, pins: [ProjectDependencyPin]) {
        self.path = path
        self.format = format
        self.pins = pins
    }
}
