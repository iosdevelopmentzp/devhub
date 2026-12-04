import DevHubDomain
import DevHubUI
import Foundation
import Testing
@testable import DevHubPresentation

@Suite struct DiskCleanupMapperTests {
    private let items = [
        DiskCleanupItem(id: "runtime:a", kind: .simulatorRuntime, name: "iOS 26.4", detail: "23E244", size: 8_000_000_000, lastUsed: .now, runtimeID: "a"),
        DiskCleanupItem(id: "cocoaPodsCache", kind: .cocoaPodsCache, paths: ["/Users/alex/Library/Caches/CocoaPods"]),
        DiskCleanupItem(id: "derivedData:small", kind: .derivedData, name: "ExampleWidget.xcodeproj", detail: "/Users/alex/Developer/example-widget/ExampleWidget.xcodeproj", paths: ["/dd/small"]),
        DiskCleanupItem(id: "staleDerivedData", kind: .staleDerivedData, paths: ["/dd/a", "/dd/b"], count: 2),
        DiskCleanupItem(id: "derivedData:large", kind: .derivedData, name: "ExampleApp.xcworkspace", detail: "/Users/alex/Developer/example-app/ExampleApp.xcworkspace", paths: ["/dd/large"]),
        DiskCleanupItem(id: "simulatorData:x", kind: .simulatorData, name: "iPhone 17 Pro", detail: "iOS 26.4", paths: ["/sim/x/data"], size: 6_000, deviceID: "x", isInUse: true),
        DiskCleanupItem(id: "simulatorData:y", kind: .simulatorData, name: "iPhone 16", detail: "iOS 18.6", paths: ["/sim/y/data"], size: 4_000, deviceID: "y"),
    ]

    private func makeSections(sizes: [DiskCleanupItem.ID: Int64] = [:], selection: Set<DiskCleanupItem.ID> = []) -> [DiskCleanupSectionModel] {
        DiskCleanupMapper.sections(items: items, sizes: sizes, measuringIDs: [], busyIDs: [], selection: selection, isXcodeRunning: false)
    }

    private func makeRow(_ item: DiskCleanupItem, size: Int64? = nil, isBusy: Bool = false, isSelected: Bool = false, isXcodeRunning: Bool = false, showsSafety: Bool = true) -> DiskCleanupRowModel {
        DiskCleanupMapper.row(for: item, size: size, isMeasuring: false, isBusy: isBusy, isSelected: isSelected, isXcodeRunning: isXcodeRunning, showsSafety: showsSafety)
    }

    private func findGroup(_ kind: DiskCleanupKind, in sections: [DiskCleanupSectionModel]) -> DiskCleanupGroupModel? {
        for case .group(let group) in sections.flatMap(\.entries) where group.id == kind {
            return group
        }
        return nil
    }

    @Test func theSectionsFollowTheAreasAndTheEntriesFollowTheKinds() {
        let sections = makeSections()

        #expect(sections.map(\.id) == [.xcode, .simulators, .packages])
        #expect(sections.map(\.title) == ["Xcode", "Simulators", "Package managers"])
        #expect(sections[0].entries.map(\.id) == ["row:staleDerivedData", "group:derivedData"])
        #expect(sections[1].entries.map(\.id) == ["group:simulatorData", "group:simulatorRuntime"])
        #expect(sections[2].entries.map(\.id) == ["row:cocoaPodsCache"])
    }

    @Test func aSectionShowsItsTotalWhenSomethingIsMeasured() {
        #expect(makeSections()[0].totalText == nil)
        #expect(makeSections(sizes: ["staleDerivedData": 900])[0].totalText != nil)
        #expect(makeSections()[1].totalText != nil)
    }

    @Test func projectsAreSortedByMeasuredSize() throws {
        let group = try #require(findGroup(.derivedData, in: makeSections(sizes: ["derivedData:large": 900, "derivedData:small": 100])))

        #expect(group.title == "DerivedData by project")
        #expect(group.rows.map(\.title) == ["ExampleApp.xcworkspace", "ExampleWidget.xcodeproj"])
        #expect(group.summary.hasPrefix("2 projects · "))
        #expect(group.tags.map(\.text) == ["rebuilt when needed"])
        #expect(group.rows.allSatisfy { $0.tags.isEmpty })
    }

    @Test func aGroupSelectsOnlyWhatCanBeCleaned() throws {
        let none = try #require(findGroup(.simulatorData, in: makeSections()))
        let all = try #require(findGroup(.simulatorData, in: makeSections(selection: ["simulatorData:y"])))
        let some = try #require(findGroup(.derivedData, in: makeSections(selection: ["derivedData:large"])))

        #expect(none.selectableIDs == ["simulatorData:y"])
        #expect(none.selection == .off)
        #expect(none.selectHint == "Select all 1")
        #expect(all.selection == .on)
        #expect(all.selectHint == "Take all 1 out of the selection")
        #expect(some.selection == .mixed)
        #expect(some.canSelect)
    }

    @Test func aStaleLineCountsItsFoldersAndWarnsThatItIsFinal() {
        let row = makeRow(items[3], size: 2048, isSelected: true)

        #expect(row.title == "DerivedData of deleted projects")
        #expect(row.detail == "2 folders whose project is gone")
        #expect(row.icon == "hammer.circle")
        #expect(row.iconTint == .green)
        #expect(row.tags.map(\.text) == ["not needed"])
        #expect(row.sizeText != nil)
        #expect(row.selection == .on)
        #expect(row.selectHint == "Take out of the selection")
        #expect(row.confirmTitle.hasPrefix("Delete DerivedData of deleted projects ("))
        #expect(row.confirmAction == "Delete")
        #expect(row.warnings == ["This cannot be undone. Nothing goes to the Trash."])
        #expect(row.deleteHint.hasSuffix("rm -rf 2 folders"))
        #expect(row.path == "/dd/a")
    }

    @Test func aRuntimeLineNamesTheCommandAndTheBuild() {
        let row = makeRow(items[0], size: items[0].size)

        #expect(row.detail.hasPrefix("build 23E244 · used "))
        #expect(row.deleteHint.hasSuffix("xcrun simctl runtime delete a"))
        #expect(row.confirmTitle.hasPrefix("Delete the iOS 26.4 simulator runtime ("))
        #expect(row.tags.map(\.text) == ["check first"])
        #expect(row.iconTint == .orange)
        #expect(row.warnings.count == 2)
        #expect(row.path == nil)
    }

    @Test func simulatorDataIsErasedAndABootedSimulatorIsLocked() {
        let booted = makeRow(items[5], size: items[5].size, showsSafety: false)
        let idle = makeRow(items[6], size: items[6].size, showsSafety: false)

        #expect(booted.canSelect == false)
        #expect(booted.canDelete == false)
        #expect(booted.tags.map(\.text) == ["booted"])
        #expect(booted.selectHint == "A booted simulator cannot be erased. Shut it down first.")
        #expect(booted.detail == "iOS 26.4 · shut it down to erase it")
        #expect(idle.canSelect)
        #expect(idle.deleteIcon == "eraser")
        #expect(idle.deleteTitle == "Erase…")
        #expect(idle.confirmAction == "Erase")
        #expect(idle.confirmTitle.hasPrefix("Erase iPhone 16 ("))
        #expect(idle.deleteHint.hasSuffix("xcrun simctl erase y"))
        #expect(idle.selectHint == "Add to the selection")
    }

    @Test func anOpenXcodeAddsAWarningOnlyToWhatXcodeWrites() {
        #expect(makeRow(items[2], isXcodeRunning: true).warnings.contains(DiskCleanupText.xcodeOpen))
        #expect(makeRow(items[1], isXcodeRunning: true).warnings.contains(DiskCleanupText.xcodeOpen) == false)
        #expect(makeRow(items[2], isXcodeRunning: false).warnings.contains(DiskCleanupText.xcodeOpen) == false)
    }

    @Test func aBusyLineCannotBeDeletedOrSelectedAgain() {
        let row = DiskCleanupMapper.row(for: items[1], size: nil, isMeasuring: true, isBusy: true, isSelected: false, isXcodeRunning: false, showsSafety: true)

        #expect(row.canDelete == false)
        #expect(row.canSelect == false)
        #expect(row.isMeasuring)
        #expect(row.sizeText == nil)
        #expect(row.confirmTitle == "Delete CocoaPods cache?")
    }

    @Test func everyKindHasATitleAnIconAndADetail() {
        for kind in DiskCleanupKind.allCases {
            let row = makeRow(DiskCleanupItem(id: kind.rawValue, kind: kind, detail: "23E244", paths: ["/Users/alex/x"]))

            #expect(row.title.isEmpty == false)
            #expect(row.icon.isEmpty == false)
            #expect(row.detail.isEmpty == false)
            #expect(row.warnings.last == DiskCleanupText.permanent)
        }
    }

    @Test func nothingFoundGivesNoSections() {
        #expect(DiskCleanupMapper.sections(items: [], sizes: [:], measuringIDs: [], busyIDs: [], selection: [], isXcodeRunning: false).isEmpty)
    }
}
