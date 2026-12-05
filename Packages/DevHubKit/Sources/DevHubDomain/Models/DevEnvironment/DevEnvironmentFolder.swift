import Foundation

package struct DevEnvironmentFolder: Hashable, Sendable {
    package enum State: Hashable, Sendable {
        case folder
        case missing
        case notFolder
    }

    package var path: String
    package var state: State
    package var commandCount: Int

    package init(path: String, state: State, commandCount: Int) {
        self.path = path
        self.state = state
        self.commandCount = commandCount
    }
}
