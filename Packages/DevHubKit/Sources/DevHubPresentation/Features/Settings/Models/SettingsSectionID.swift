import Foundation
import DevHubDomain
import DevHubUI

enum SettingsSectionID: String, CaseIterable, Identifiable {
    case general
    case notifications
    case usage
    case requests
    case projects
    case config
    case tools
    case tickets
    case git
    case doctor
    case disk
    case about

    var id: String {
        rawValue
    }

    func anchorTitle(_ words: CodeHostWords) -> String {
        switch self {
        case .general: "General"
        case .notifications: "Notifications"
        case .usage: "AI Usage"
        case .requests: words.requestsTitle
        case .projects: "Projects"
        case .config: "Config"
        case .tools: "Tools"
        case .tickets: "Tickets"
        case .git: "Git"
        case .doctor: "Doctor"
        case .disk: "Disk"
        case .about: "About"
        }
    }

    var systemImage: String {
        switch self {
        case .general: "gearshape"
        case .notifications: "bell"
        case .usage: "gauge.with.dots.needle.33percent"
        case .requests: "arrow.triangle.merge"
        case .projects: "folder"
        case .config: "doc.badge.gearshape"
        case .tools: "hammer"
        case .tickets: "ticket"
        case .git: "arrow.triangle.branch"
        case .doctor: "stethoscope"
        case .disk: "internaldrive"
        case .about: "info.circle"
        }
    }
}
