import CryptoKit
import Foundation
import DevHubDomain

enum ClipboardContentHasher {
    static func hash(of payload: ClipboardPayload) -> String? {
        switch payload {
        case .notRead, .empty:
            nil
        case .text(let text):
            hex(SHA256.hash(data: Data(text.utf8)))
        case .image(let data):
            hex(SHA256.hash(data: data))
        }
    }

    private static func hex(_ digest: SHA256.Digest) -> String {
        digest.map { String(format: "%02x", $0) }.joined()
    }
}
