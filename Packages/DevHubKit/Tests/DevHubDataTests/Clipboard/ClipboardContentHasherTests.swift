import DevHubDomain
import Foundation
import Testing
@testable import DevHubData

@Suite struct ClipboardContentHasherTests {
    @Test func theSameContentGivesTheSameHash() {
        #expect(ClipboardContentHasher.hash(of: .text("main")) == ClipboardContentHasher.hash(of: .text("main")))
        #expect(ClipboardContentHasher.hash(of: .text("main")) != ClipboardContentHasher.hash(of: .text("dev")))
        #expect(ClipboardContentHasher.hash(of: .image(Data([1, 2]))) == ClipboardContentHasher.hash(of: .image(Data([1, 2]))))
    }

    @Test func theHashIsSHA256InHex() {
        #expect(ClipboardContentHasher.hash(of: .text("abc")) == "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad")
    }

    @Test(arguments: [ClipboardPayload.empty, .notRead])
    func nothingReadHasNoHash(payload: ClipboardPayload) {
        #expect(ClipboardContentHasher.hash(of: payload) == nil)
    }
}
