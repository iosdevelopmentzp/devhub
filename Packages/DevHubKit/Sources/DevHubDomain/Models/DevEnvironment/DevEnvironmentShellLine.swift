import Foundation

package struct DevEnvironmentShellLine: Hashable, Sendable {
    package enum Kind: Hashable, Sendable {
        case path(folders: [String])
        case source(file: String)
    }

    package var number: Int
    package var text: String
    package var kind: Kind

    package init(number: Int, text: String, kind: Kind) {
        self.number = number
        self.text = text
        self.kind = kind
    }
}
