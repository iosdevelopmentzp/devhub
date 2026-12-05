import DevHubDomain
import DevHubUI
import DevHubTestSupport
import Foundation
import Testing
@testable import DevHubPresentation

@MainActor
@Suite struct ProjectDependenciesStoreTests {
    private typealias Fixture = ProjectDependencyReportFixture

    private let harness = StoreHarness()

    private var repository: SpyProjectDependencyRepository {
        harness.spies.projectDependencies
    }

    private var store: ProjectDependenciesStore {
        harness.projectDependencies
    }

    init() {
        harness.spies.projectDependencies.result = Fixture.snapshot
    }

    @Test func appearingReadsTheActiveCheckoutOnce() async {
        await store.appear()
        await store.appear()

        #expect(repository.calls == [SpyProjectDependencyRepository.Call(checkout: harness.workContext.checkoutPath, container: nil)])
        #expect(store.hasRead)
        #expect(store.hasFiles)
        #expect(store.isReading == false)
        #expect(store.countText == "4 packages · 2 direct")
        #expect(store.sections.first?.rows.map(\.name) == ["sample-a", "sample-b"])
        #expect(store.findings.map(\.title) == ["sample-d follows the branch main"])
        #expect(store.managers.isEmpty)
    }

    @Test func refreshReadsAgain() async {
        await store.appear()
        await store.refresh()

        #expect(repository.calls.count == 2)
    }

    @Test func aCheckoutWithoutFilesIsEmpty() async {
        repository.result = ProjectDependencySnapshot(checkout: "/p")

        await store.appear()

        #expect(store.isEmpty)
        #expect(store.countText == "No packages")
    }

    @Test func toggleOpensAndClosesARowWithItsChildren() async {
        await store.appear()
        let b = Fixture.id("sample-b")
        let c = [b, Fixture.id("sample-c")].joined(separator: ProjectDependencyRowMapper.rowIDSeparator)

        store.toggle(b)
        store.toggle(c)
        let opened = store.sections.first?.rows.count
        store.toggle(b)
        store.toggle(b)

        #expect(opened == 5)
        #expect(store.sections.first?.rows.count == 4)
    }

    @Test func theModeTheManagerAndTheFilterRebuildTheRows() async {
        repository.result.podLock = Fixture.pods
        repository.result.podManifestState = .inSync
        await store.appear()

        store.setMode(.list)
        #expect(store.sections.first?.rows.count == 6)
        store.setManager(.cocoaPods)
        #expect(store.sections.first?.rows.map(\.name) == ["SampleCore", "SamplePod"])
        store.setQuery("core")
        #expect(store.sections.first?.rows.map(\.name) == ["SampleCore"])
        store.setQuery("nothing")
        #expect(store.hasNoMatch)
        #expect(store.managers == ProjectDependencyManagerFilter.allCases)
    }

    @Test func selectingARowShowsItsDetailsAndASecondClickHidesThem() async {
        await store.appear()
        let a = Fixture.id("sample-a")

        store.select(a)
        let shown = store.details?.dependencyID
        store.select(a)

        #expect(shown == a)
        #expect(store.details == nil)
        #expect(store.selectedRowID == nil)
    }

    @Test func showingAPackageOfAFindingOpensTheWayToIt() async {
        await store.appear()

        store.select(dependencyID: Fixture.id("sample-d"))

        #expect(store.selectedRowID == [Fixture.id("sample-b"), Fixture.id("sample-d")].joined(separator: ProjectDependencyRowMapper.rowIDSeparator))
        #expect(store.details?.dependencyID == Fixture.id("sample-d"))
    }

    @Test func aChangeOfTheCheckoutReadsAgainOnlyWhileShown() async throws {
        await store.appear()
        store.disappear()

        harness.events.post(.checkoutChanged)
        harness.events.post(.branchesChanged)
        #expect(repository.calls.count == 1)

        await store.appear()
        #expect(repository.calls.count == 2)

        harness.events.post(.branchesChanged)
        try await waitUntil { repository.calls.count == 3 }
    }

    @Test func aProjectChangeForgetsTheOpenRowsAndTheSelection() async {
        await store.appear()
        store.toggle(Fixture.id("sample-a"))
        store.select(Fixture.id("sample-a"))
        store.disappear()

        harness.events.post(.projectChanged)
        await store.appear()

        #expect(store.selectedRowID == nil)
        #expect(store.details == nil)
        #expect(store.sections.first?.rows.count == 2)
    }

    @Test func aFileThatCannotBeReadIsLoggedOnce() async {
        repository.result.unreadableFiles = ["/p/Package.resolved"]

        await store.appear()
        await store.refresh()

        #expect(harness.activity.events.map(\.title) == ["Cannot read a dependency file"])
        #expect(harness.activity.events.first?.outcome == .failure)
    }
}
