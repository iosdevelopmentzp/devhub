import Foundation

package struct DevEnvironmentPathSource: Hashable, Sendable {
    package var file: String
    package var line: Int?

    package init(file: String, line: Int?) {
        self.file = file
        self.line = line
    }
}
