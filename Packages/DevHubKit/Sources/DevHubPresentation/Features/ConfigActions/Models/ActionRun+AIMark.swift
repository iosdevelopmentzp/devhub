import Foundation
import DevHubDomain

extension ActionRun {
    var isAI: Bool {
        guard case .ai = self else { return false }
        return true
    }
}
