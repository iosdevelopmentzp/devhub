import DevHubDomain
import Foundation
import Testing
@testable import DevHubData

@Suite struct ProjectDependencyPodfileScannerTests {
    @Test func listsThePodsOfEveryTarget() {
        let targets = ProjectDependencyPodfileScanner.targets(ProjectDependencyFixture.podfile)

        #expect(targets == [
            ProjectDependencyPodfileTarget(name: "", pods: ["SampleShared"]),
            ProjectDependencyPodfileTarget(name: "App", pods: ["SampleAnalytics", "SampleLocal"]),
            ProjectDependencyPodfileTarget(name: "AppTests", pods: ["SampleTestKit"]),
            ProjectDependencyPodfileTarget(name: "Widgets", pods: ["SampleUtilities"]),
        ])
    }
}
