import CoreGraphics
import Testing
@testable import DevHubUI

@Suite struct FlowStepsFitTests {
    private let labels: [CGFloat] = [40, 40, 40]

    @Test func labelsShowWithoutAWidthLimit() {
        #expect(FlowStepsFit.showsLabels(style: .regular, labelWidths: labels, available: nil))
        #expect(FlowStepsFit.showsLabels(style: .compact, labelWidths: labels, available: nil))
    }

    @Test func marksNeverShowLabels() {
        #expect(FlowStepsFit.showsLabels(style: .marks, labelWidths: labels, available: nil) == false)
        #expect(FlowStepsFit.showsLabels(style: .marks, labelWidths: labels, available: 2_000) == false)
    }

    @Test func columnsHideTheLabelsWhenTwoNeighboursTouch() {
        let cases: [(available: CGFloat, shows: Bool)] = [
            (600, true),
            (144, true),
            (143, false),
            (60, false)
        ]

        for (available, shows) in cases {
            #expect(FlowStepsFit.showsLabels(style: .regular, labelWidths: labels, available: available) == shows)
        }
    }

    @Test func aWideLabelFitsWhenItsNeighboursAreNarrow() {
        #expect(FlowStepsFit.columnsFit(labelWidths: [20, 70, 20], available: 159))
        #expect(FlowStepsFit.columnsFit(labelWidths: [20, 70, 20], available: 158) == false)
    }

    @Test func anEdgeLabelMustStayInsideItsColumn() {
        #expect(FlowStepsFit.columnsFit(labelWidths: [90, 10, 10], available: 270))
        #expect(FlowStepsFit.columnsFit(labelWidths: [90, 10, 10], available: 269) == false)
    }

    @Test func noStepsAlwaysFit() {
        #expect(FlowStepsFit.columnsFit(labelWidths: [], available: 0))
    }

    @Test func columnsIdealWidthGivesEveryColumnTheWidestLabel() {
        #expect(FlowStepsFit.columnsIdealWidth(style: .regular, labelWidths: [40, 60, 20]) == 3 * (60 + FlowStepsFit.labelGap))
        #expect(FlowStepsFit.columnsIdealWidth(style: .regular, labelWidths: [10, 10]) == 2 * (26 + FlowStepsFit.labelGap))
    }

    @Test func inlineLabelsHideWhenTheShortestLinesDoNotFit() {
        let needed = 3 * (18 + FlowStepsFit.inlineSpacing + 40) + 2 * FlowStepsFit.minimumConnector

        #expect(FlowStepsFit.showsLabels(style: .compact, labelWidths: labels, available: needed))
        #expect(FlowStepsFit.showsLabels(style: .compact, labelWidths: labels, available: needed - 1) == false)
    }

    @Test func inlineConnectorsShareTheFreeWidthUpToTheLongestLine() {
        let items = 3 * (18 + FlowStepsFit.inlineSpacing + 40)
        let cases: [(available: CGFloat, connector: CGFloat)] = [
            (items + 60, 30),
            (items + 2_000, FlowStepsFit.maximumConnector),
            (items, FlowStepsFit.minimumConnector)
        ]

        for (available, connector) in cases {
            #expect(FlowStepsFit.connector(style: .compact, labelWidths: labels, showsLabels: true, available: available) == connector)
        }
    }

    @Test func inlineConnectorsWithoutLabelsGetShorterBeforeTheyStop() {
        #expect(FlowStepsFit.connector(style: .compact, labelWidths: labels, showsLabels: false, available: 54) == FlowStepsFit.markConnector)
        #expect(FlowStepsFit.connector(style: .compact, labelWidths: labels, showsLabels: false, available: 74) == 10)
    }

    @Test func marksUseShortFixedConnectors() {
        #expect(FlowStepsFit.connector(style: .marks, labelWidths: labels, showsLabels: false, available: 2_000) == FlowStepsFit.markConnector)
        #expect(FlowStepsFit.inlineWidth(style: .marks, labelWidths: labels, showsLabels: false, connector: FlowStepsFit.markConnector) == 3 * 10 + 2 * FlowStepsFit.markConnector)
    }

    @Test func oneStepHasNoConnector() {
        #expect(FlowStepsFit.connector(style: .compact, labelWidths: [40], showsLabels: true, available: 300) == 0)
    }
}
