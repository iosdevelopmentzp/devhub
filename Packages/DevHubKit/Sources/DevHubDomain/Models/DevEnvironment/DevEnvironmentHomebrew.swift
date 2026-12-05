import Foundation

package struct DevEnvironmentHomebrew: Hashable, Sendable {
    package var prefix: String
    package var version: String?
    package var onRequest: [DevEnvironmentPackage]
    package var dependencies: [DevEnvironmentPackage]
    package var casks: [DevEnvironmentPackage]

    package init(prefix: String, version: String?, onRequest: [DevEnvironmentPackage], dependencies: [DevEnvironmentPackage], casks: [DevEnvironmentPackage]) {
        self.prefix = prefix
        self.version = version
        self.onRequest = onRequest
        self.dependencies = dependencies
        self.casks = casks
    }
}
