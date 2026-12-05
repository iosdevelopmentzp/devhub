import DevHubDomain
import Testing
@testable import DevHubMocks

@Suite struct MockProjectDependencyRepositoryTests {
    @Test func answersTheMockSnapshotWithFindings() async {
        let snapshot = await MockProjectDependencyRepository().snapshot(checkout: MockData.projectDependencyCheckout, container: nil)
        let graph = ProjectDependencyGraphPolicy.graph(snapshot)

        #expect(snapshot == MockData.projectDependencySnapshot)
        #expect(graph.linksKnown == [.swiftPackages, .cocoaPods])
        #expect(ProjectDependencyFindingPolicy.findings(snapshot, graph: graph).isEmpty == false)
    }
}
