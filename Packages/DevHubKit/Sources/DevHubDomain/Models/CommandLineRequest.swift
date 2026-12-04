import Foundation

package struct CommandLineRequest: Hashable, Sendable {
    package var command: String
    package var folder: String
    package var environment: [String: String]

    package init(command: String, folder: String, environment: [String: String]) {
        self.command = command
        self.folder = folder
        self.environment = environment
    }
}
