import Foundation
import DevHubDomain

struct MockProjectDependencyRepository: ProjectDependencyRepository {
    func snapshot(checkout: String, container: String?) async -> ProjectDependencySnapshot {
        try? await Task.sleep(for: .milliseconds(200))
        return MockData.projectDependencySnapshot
    }
}
