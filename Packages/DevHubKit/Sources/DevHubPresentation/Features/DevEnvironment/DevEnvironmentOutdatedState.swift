import Foundation
import DevHubDomain

enum DevEnvironmentOutdatedState: Equatable {
    case idle
    case checking
    case loaded([DevEnvironmentOutdatedPackage])
    case failed(String)

    var packages: [DevEnvironmentOutdatedPackage]? {
        guard case .loaded(let packages) = self else { return nil }
        return packages
    }
}
