import Testing
@testable import DevHubUI

@Suite struct AvatarAppearanceTests {
    @Test func hashIsFNV1aOfTheLowercasedName() {
        #expect(AvatarAppearance.hash(of: "") == 0xcbf2_9ce4_8422_2325)
        #expect(AvatarAppearance.hash(of: "a") == 0xaf63_dc4c_8601_ec8c)
        #expect(AvatarAppearance.hash(of: "foobar") == 0x8594_4171_f739_67e8)
    }

    @Test func theSameNameGetsTheSameTintInEveryRun() {
        let expected: [(String, Tint)] = [
            ("alex", .pink),
            ("sam", .purple),
            ("Lee Park", .green),
            ("robin", .indigo),
            ("kim", .blue),
            ("a", .teal)
        ]

        for (name, tint) in expected {
            #expect(AvatarAppearance.tint(for: name) == tint)
        }
    }

    @Test func caseAndOuterSpacesDoNotChangeTheTint() {
        #expect(AvatarAppearance.tint(for: "Alex") == AvatarAppearance.tint(for: "alex"))
        #expect(AvatarAppearance.tint(for: " alex ") == AvatarAppearance.tint(for: "alex"))
    }

    @Test func theTintIsNeverAStatusColour() {
        #expect(AvatarAppearance.palette.contains(.red) == false)
        #expect(AvatarAppearance.palette.contains(.orange) == false)
        #expect(AvatarAppearance.palette.contains(.secondary) == false)
    }

    @Test func anEmptyNameHasAQuestionMarkAndATint() {
        #expect(AvatarAppearance.initials(for: "") == "?")
        #expect(AvatarAppearance.initials(for: "   ") == "?")
        #expect(AvatarAppearance.tint(for: "") == .pink)
    }

    @Test func aNameOfOneWordGivesOneLetter() {
        #expect(AvatarAppearance.initials(for: "alex") == "A")
        #expect(AvatarAppearance.initials(for: "@sam") == "S")
    }

    @Test func aNameOfSeveralWordsGivesTheFirstTwoLetters() {
        #expect(AvatarAppearance.initials(for: "Lee Park") == "LP")
        #expect(AvatarAppearance.initials(for: "github-actions[bot]") == "GA")
        #expect(AvatarAppearance.initials(for: "alex.kim_smith") == "AK")
    }
}
