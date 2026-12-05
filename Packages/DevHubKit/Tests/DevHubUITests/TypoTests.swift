import SwiftUI
import Testing
@testable import DevHubUI

@Suite struct TypoTests {
    @Test func titlesAreSemibold() {
        #expect(Typo.display == Font.system(size: 20, weight: .semibold))
        #expect(Typo.title == Font.system(size: 15, weight: .semibold))
        #expect(Typo.rowTitle == Font.system(size: 13, weight: .semibold))
    }

    @Test func textToReadIsNeverUnderElevenPoints() {
        #expect(Typo.body == Font.system(size: 13))
        #expect(Typo.bodyLineSpacing == 3)
        #expect(Typo.label == Font.system(size: 12))
        #expect(Typo.meta == Font.system(size: 11))
        #expect(Typo.mono == Font.system(size: 11, design: .monospaced))
    }

    @Test func tenPointsIsOnlyForTagsAndCounts() {
        #expect(Typo.micro == Font.system(size: 10, weight: .semibold))
    }
}
