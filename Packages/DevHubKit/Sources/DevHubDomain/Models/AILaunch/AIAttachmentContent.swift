import Foundation

package enum AIAttachmentContent: Hashable, Sendable {
    case text(String)
    case lines([String])
    case file(String)
    case link(String)
}
