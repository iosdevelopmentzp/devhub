import Foundation
import DevHubDomain
import DevHubUI

struct UsageChipModel: Equatable {
    var text: String
    var fraction: Double?
    var barTint: Tint?
    var showsWarning: Bool
    var hint: String

    static let preview = UsageChipModel(
        text: "35% · 18% · 32% · 42%",
        fraction: 0.42,
        barTint: nil,
        showsWarning: false,
        hint: "Claude: Session 35%, Week 18%, Week · Fable 32%. Copilot: Premium 42%. The bar shows the fullest limit, Premium. Click for the details of today."
    )
}
