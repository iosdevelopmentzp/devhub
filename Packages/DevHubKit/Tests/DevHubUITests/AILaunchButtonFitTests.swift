import CoreGraphics
import Testing
@testable import DevHubUI

@Suite struct AILaunchButtonFitTests {
    @Test(arguments: [
        (nil, AILaunchButtonForm.full),
        (400, .full),
        (190, .full),
        (189.5, .short),
        (70, .short),
        (69, .icon),
        (24, .icon),
        (0, .icon)
    ] as [(CGFloat?, AILaunchButtonForm)])
    func theWidestFormThatFitsWins(available: CGFloat?, expected: AILaunchButtonForm) {
        #expect(form(largest: .full, available: available) == expected)
    }

    @Test(arguments: [
        (nil, AILaunchButtonForm.short),
        (400, .short),
        (70, .short),
        (69, .icon)
    ] as [(CGFloat?, AILaunchButtonForm)])
    func theShortLargestFormNeverGrowsToFull(available: CGFloat?, expected: AILaunchButtonForm) {
        #expect(form(largest: .short, available: available) == expected)
    }

    @Test(arguments: [nil, 0, 400] as [CGFloat?])
    func theIconLargestFormStaysAnIcon(available: CGFloat?) {
        #expect(form(largest: .icon, available: available) == .icon)
    }

    private func form(largest: AILaunchButtonForm, available: CGFloat?) -> AILaunchButtonForm {
        AILaunchButtonFit.form(largest: largest, fullWidth: 190, shortWidth: 70, available: available)
    }
}
