import Foundation
import DevHubDomain
import DevHubUI

enum AIActivitySummaryText {
    static func text(working: Int, waiting: Int) -> String? {
        let parts = [
            working > 0 ? "\(working) working" : nil,
            waiting > 0 ? "\(waiting) \(waiting == 1 ? "waits" : "wait")" : nil
        ]
        let text = parts.compactMap { $0 }.joined(separator: " · ")
        return text.isEmpty ? nil : text
    }
}
