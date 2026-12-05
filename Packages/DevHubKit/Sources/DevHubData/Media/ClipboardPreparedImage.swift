import Foundation

struct ClipboardPreparedImage: Sendable {
    let png: Data
    let thumbnail: Data
    let width: Int
    let height: Int
}
