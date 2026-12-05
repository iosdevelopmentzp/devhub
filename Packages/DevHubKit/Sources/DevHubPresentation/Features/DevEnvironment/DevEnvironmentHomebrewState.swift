import Foundation
import DevHubDomain

enum DevEnvironmentHomebrewState: Equatable {
    case idle
    case loading
    case loaded(DevEnvironmentHomebrew)
    case failed(String)
}
