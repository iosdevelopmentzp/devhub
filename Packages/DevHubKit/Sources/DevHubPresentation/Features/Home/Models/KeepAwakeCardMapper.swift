import Foundation
import DevHubUI

enum KeepAwakeCardMapper {
    static let displayTitle = "Keep Display On"
    static let lidNote = "Closing the lid still puts the Mac to sleep"

    static func model(isActive: Bool, keepsDisplayOn: Bool) -> KeepAwakeCardModel {
        KeepAwakeCardModel(
            isActive: isActive,
            title: "Keep Mac awake",
            subtitle: subtitle(isActive: isActive, keepsDisplayOn: keepsDisplayOn),
            systemImage: systemImage(isActive: isActive, keepsDisplayOn: keepsDisplayOn),
            tint: isActive ? .orange : .gray,
            keepsDisplayOn: keepsDisplayOn,
            displayTitle: displayTitle,
            displayNote: keepsDisplayOn ? "The display stays on too. \(lidNote)" : "The display can turn off. \(lidNote)",
            chipTitle: isActive ? "Awake" : "Keep awake",
            chipHint: chipHint(isActive: isActive, keepsDisplayOn: keepsDisplayOn)
        )
    }

    private static func subtitle(isActive: Bool, keepsDisplayOn: Bool) -> String {
        guard isActive else { return "Off. The Mac sleeps as usual" }
        guard keepsDisplayOn else { return "On until you turn it off or quit DevHub" }
        return "On with the display until you turn it off or quit DevHub"
    }

    private static func chipHint(isActive: Bool, keepsDisplayOn: Bool) -> String {
        let click = isActive ? "Click to let the Mac sleep." : "Click to keep the Mac awake."
        return "\(subtitle(isActive: isActive, keepsDisplayOn: keepsDisplayOn)). \(click) The arrow has \(displayTitle)."
    }

    private static func systemImage(isActive: Bool, keepsDisplayOn: Bool) -> String {
        guard isActive else { return "moon.zzz.fill" }
        return keepsDisplayOn ? "display" : "cup.and.saucer.fill"
    }
}
