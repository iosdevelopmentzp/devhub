import Foundation

package struct DevEnvironmentPackage: Identifiable, Hashable, Sendable {
    package var name: String
    package var version: String
    package var summary: String?

    package init(name: String, version: String, summary: String?) {
        self.name = name
        self.version = version
        self.summary = summary
    }

    package var id: String {
        name
    }
}
