import Foundation

package struct UsageAlert: Hashable, Sendable {
    package enum Provider: String, Codable, CaseIterable, Sendable {
        case claude
        case copilot
    }

    package enum Kind: Hashable, Sendable {
        case reached(step: Int)
        case refreshed
    }

    package var provider: Provider
    package var limit: UsageLimit
    package var kind: Kind

    package init(provider: Provider, limit: UsageLimit, kind: Kind) {
        self.provider = provider
        self.limit = limit
        self.kind = kind
    }
}
