import Foundation

package struct DevEnvironmentPathEntry: Identifiable, Hashable, Sendable {
    package enum Status: Hashable, Sendable {
        case ok
        case missing
        case twice(firstNumber: Int)
        case notFolder
        case empty
    }

    package var number: Int
    package var path: String
    package var status: Status
    package var commandCount: Int
    package var source: DevEnvironmentPathSource?

    package init(number: Int, path: String, status: Status, commandCount: Int, source: DevEnvironmentPathSource?) {
        self.number = number
        self.path = path
        self.status = status
        self.commandCount = commandCount
        self.source = source
    }

    package var id: Int {
        number
    }
}
