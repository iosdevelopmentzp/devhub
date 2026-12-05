import Foundation

package struct DevEnvironmentOutdatedPackage: Identifiable, Hashable, Sendable {
    package var name: String
    package var installed: String
    package var latest: String
    package var isCask: Bool

    package init(name: String, installed: String, latest: String, isCask: Bool) {
        self.name = name
        self.installed = installed
        self.latest = latest
        self.isCask = isCask
    }

    package var id: String {
        name
    }
}
