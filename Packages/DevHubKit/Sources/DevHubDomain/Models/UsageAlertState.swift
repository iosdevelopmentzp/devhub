import Foundation

package struct UsageAlertState: Codable, Hashable, Sendable {
    package struct Window: Codable, Hashable, Sendable {
        package var resetsAt: Date?
        package var sentStep: Int?

        package init(resetsAt: Date?, sentStep: Int?) {
            self.resetsAt = resetsAt
            self.sentStep = sentStep
        }
    }

    package var windows: [String: Window]

    package init(windows: [String: Window] = [:]) {
        self.windows = windows
    }

    package static func key(provider: UsageAlert.Provider, limitID: String) -> String {
        "\(provider.rawValue)/\(limitID)"
    }

    package func window(provider: UsageAlert.Provider, limitID: String) -> Window? {
        windows[Self.key(provider: provider, limitID: limitID)]
    }
}
