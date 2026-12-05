import CoreGraphics
import Testing
@testable import DevHubPresentation

@Suite struct ConfigActionGridColumnsTests {
    @Test(arguments: [
        (CGFloat(0), 1),
        (387, 1),
        (388, 2),
        (585, 2),
        (586, 3),
        (612, 3),
        (692, 3),
        (783, 3),
        (784, 4),
        (1172, 5),
        (1272, 6),
    ])
    func tilesTakeAsManyColumnsAsFitTheMinimumTileWidth(width: CGFloat, columns: Int) {
        #expect(ConfigActionGridColumns.tiles(width: width) == columns)
    }

    @Test(arguments: [
        (CGFloat(0), 2),
        (612, 2),
        (692, 2),
        (899, 2),
        (900, 3),
        (1199, 3),
        (1200, 4),
        (1500, 5),
    ])
    func scriptCardsHaveTwoColumnsInThePanelAndThreeFrom900(width: CGFloat, columns: Int) {
        #expect(ConfigActionGridColumns.cards(width: width) == columns)
    }

    @Test(arguments: [
        (CGFloat(692), 1, 1),
        (692, 2, 2),
        (692, 5, 3),
        (500, 5, 2),
        (1200, 5, 5),
        (1200, 0, 1),
    ])
    func inputsNeverHaveMoreColumnsThanFields(width: CGFloat, count: Int, columns: Int) {
        #expect(ConfigActionGridColumns.inputs(width: width, count: count) == columns)
    }
}
