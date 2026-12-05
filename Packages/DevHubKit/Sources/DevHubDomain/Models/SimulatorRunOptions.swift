import Foundation

package struct SimulatorRunOptions: Codable, Hashable, Sendable {
    package var scheme: String
    package var configuration: String
    package var incremental: Bool
    package var cleanInstall: Bool
    package var profileID: String?

    package init(
        scheme: String,
        configuration: String,
        incremental: Bool,
        cleanInstall: Bool,
        profileID: String?
    ) {
        self.scheme = scheme
        self.configuration = configuration
        self.incremental = incremental
        self.cleanInstall = cleanInstall
        self.profileID = profileID
    }
}
