import Foundation

package enum AITextPlace: String, CaseIterable, Codable, CodingKeyRepresentable, Sendable {
    case commitMessage
    case newRequest
    case explain
}
