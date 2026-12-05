import Foundation
import DevHubDomain
import DevHubUI

enum KeepAwakeCardMapper {
    static let displayTitle = "Keep Display On"
    static let lidNote = "Closing the lid still puts the Mac to sleep"

    static func model(isActive: Bool, keepsDisplayOn: Bool) -> KeepAwakeCardModel {
        model(isActive: isActive, keepsDisplayOn: keepsDisplayOn, heldReason: isActive ? .manual : nil)
    }

    static func model(isActive: Bool, keepsDisplayOn: Bool, heldReason: KeepAwakeReason?) -> KeepAwakeCardModel {
        KeepAwakeCardModel(
            isActive: isActive,
            isAwake: heldReason != nil,
            title: "Keep Mac awake",
            subtitle: subtitle(heldReason: heldReason, keepsDisplayOn: keepsDisplayOn),
            systemImage: systemImage(heldReason: heldReason, keepsDisplayOn: keepsDisplayOn),
            tint: heldReason != nil ? .orange : .gray,
            keepsDisplayOn: keepsDisplayOn,
            displayTitle: displayTitle,
            displayNote: keepsDisplayOn ? "The display stays on too. \(lidNote)" : "The display can turn off. \(lidNote)",
            chipTitle: heldReason.map(KeepAwakeReasonText.chipTitle) ?? "Keep awake",
            chipHint: chipHint(isActive: isActive, heldReason: heldReason, keepsDisplayOn: keepsDisplayOn)
        )
    }

    private static func subtitle(heldReason: KeepAwakeReason?, keepsDisplayOn: Bool) -> String {
        guard let heldReason else { return "Off. The Mac sleeps as usual" }
        let display = keepsDisplayOn ? " with the display" : ""
        return "On\(display) \(KeepAwakeReasonText.whileText(heldReason))"
    }

    private static func chipHint(isActive: Bool, heldReason: KeepAwakeReason?, keepsDisplayOn: Bool) -> String {
        let subtitle = subtitle(heldReason: heldReason, keepsDisplayOn: keepsDisplayOn)
        let release = heldReason == nil || heldReason == .manual ? "" : " The Mac can sleep 30 seconds after this work ends."
        let click = isActive ? "Click to let the Mac sleep." : "Click to keep the Mac awake."
        return "\(subtitle).\(release) \(click) The arrow has \(displayTitle)."
    }

    private static func systemImage(heldReason: KeepAwakeReason?, keepsDisplayOn: Bool) -> String {
        guard heldReason != nil else { return "moon.zzz.fill" }
        return keepsDisplayOn ? "display" : "cup.and.saucer.fill"
    }
}
