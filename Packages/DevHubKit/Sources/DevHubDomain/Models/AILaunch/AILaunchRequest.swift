import Foundation

package struct AILaunchRequest: Hashable, Sendable {
    package var touchpoint: AILaunchTouchpoint
    package var problemKey: String
    package var subject: String
    package var count: Int?
    package var checkout: AILaunchCheckout
    package var facts: AILaunchFacts
    package var attachments: [AIAttachment]
    package var values: [String: String]
    package var label: String? = nil

    package init(
        touchpoint: AILaunchTouchpoint,
        problemKey: String,
        subject: String,
        count: Int? = nil,
        checkout: AILaunchCheckout,
        facts: AILaunchFacts = .none,
        attachments: [AIAttachment] = [],
        values: [String: String] = [:],
        label: String? = nil
    ) {
        self.touchpoint = touchpoint
        self.problemKey = problemKey
        self.subject = subject
        self.count = count
        self.checkout = checkout
        self.facts = facts
        self.attachments = attachments
        self.values = values
        self.label = label
    }

    package var stateKey: String {
        touchpoint.rawValue + ":" + problemKey
    }
}
