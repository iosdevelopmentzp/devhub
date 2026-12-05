import CoreGraphics
import Testing
@testable import DevHubPresentation

@Suite struct FeatureTabStripLayoutTests {
    @Test(arguments: [
        (ideals: [CGFloat](), available: CGFloat(100), spacing: CGFloat(4), widths: [CGFloat]()),
        (ideals: [40, 50, 30], available: 312, spacing: 6, widths: [100, 100, 100]),
        (ideals: [40, 90, 30], available: 248, spacing: 4, widths: [75, 90, 75]),
        (ideals: [60, 90, 20, 20], available: 200, spacing: 0, widths: [60, 90, 25, 25]),
        (ideals: [60, 90], available: 100, spacing: 0, widths: [60, 90])
    ])
    func everyTabGetsAnEqualShareUnlessItsTitleIsWider(ideals: [CGFloat], available: CGFloat, spacing: CGFloat, widths: [CGFloat]) {
        #expect(FeatureTabStripLayout.widths(for: ideals, available: available, spacing: spacing) == widths)
    }

    @Test func theIdealWidthIsTheSumOfTheTabsAndTheGaps() {
        #expect(FeatureTabStripLayout.idealWidth(of: [40, 50, 30], spacing: 4) == 128)
        #expect(FeatureTabStripLayout.idealWidth(of: [40], spacing: 4) == 40)
        #expect(FeatureTabStripLayout.idealWidth(of: [], spacing: 4) == 0)
    }
}
