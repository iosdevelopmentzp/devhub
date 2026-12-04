import DevHubDomain
import Foundation
import Testing
@testable import DevHubPresentation

@Suite struct DiskSelectionMapperTests {
    private let items = [
        DiskCleanupItem(id: "stale", kind: .staleDerivedData, size: 100),
        DiskCleanupItem(id: "dd:a", kind: .derivedData, name: "ExampleApp.xcworkspace"),
        DiskCleanupItem(id: "dd:b", kind: .derivedData, name: "ExampleWidget.xcodeproj"),
        DiskCleanupItem(id: "previews", kind: .previewSimulators, count: 2),
        DiskCleanupItem(id: "npm", kind: .npmCache),
    ]

    private func makeModel(_ selection: Set<DiskCleanupItem.ID>, progress: DiskCleanupProgress? = nil, isXcodeRunning: Bool = false) -> DiskSelectionModel {
        DiskSelectionMapper.model(items: items, sizes: ["dd:a": 50], selection: selection, progress: progress, isXcodeRunning: isXcodeRunning)
    }

    @Test func nothingSelectedCannotBeCleaned() {
        let model = makeModel([])

        #expect(model.summary == "Nothing selected")
        #expect(model.canClean == false)
        #expect(model.cleanHint == "Select what to delete first")
        #expect(model.progressText == nil)
    }

    @Test func theSummaryCountsTheSelectionAndItsSize() {
        let model = makeModel(["stale", "dd:a", "gone"])

        #expect(model.summary.hasPrefix("2 selected · "))
        #expect(model.canClean)
        #expect(model.confirmTitle.hasPrefix("Delete 2 places ("))
        #expect(model.cleanHint == "Deletes the selected 2 places for good, not to the Trash")
    }

    @Test func aSelectionWithoutASizeNamesOnlyTheCount() {
        let model = makeModel(["npm"])

        #expect(model.summary == "1 selected")
        #expect(model.confirmTitle == "Delete 1 place?")
    }

    @Test func theWarningsNameEachKindOnceInTheOrderOfTheList() {
        let model = makeModel(["previews", "dd:a", "dd:b", "npm"])

        #expect(model.warnings == [
            "DerivedData by project: The next build of this project starts from the beginning.",
            "Preview simulators: A preview that runs now stops. Xcode creates the simulators again.",
            "This cannot be undone. Nothing goes to the Trash.",
        ])
    }

    @Test func anOpenXcodeWarnsWhenTheSelectionTouchesItsFiles() {
        #expect(makeModel(["dd:a"], isXcodeRunning: true).warnings.contains(DiskCleanupText.xcodeOpen))
        #expect(makeModel(["npm"], isXcodeRunning: true).warnings == [DiskCleanupText.permanent])
    }

    @Test func aRunningCleanShowsItsStepAndLocksTheButton() {
        let model = makeModel(["stale"], progress: DiskCleanupProgress(done: 1, total: 3, title: "npm cache"))

        #expect(model.progressText == "Deleting 2 of 3: npm cache")
        #expect(model.canClean == false)
    }
}
