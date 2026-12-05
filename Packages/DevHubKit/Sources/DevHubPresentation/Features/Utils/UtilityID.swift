import DevHubDomain
import DevHubUI

struct UtilityID: RawRepresentable, Hashable, CaseIterable, ExpressibleByStringLiteral {
    let rawValue: String

    static let compressVideo: UtilityID = "compressVideo"
    static let tickets: UtilityID = "tickets"
    static let disk: UtilityID = "disk"
    static let ports: UtilityID = "ports"
    static let environment: UtilityID = "environment"
    static let clipboard: UtilityID = "clipboard"
    static let dependencies: UtilityID = "dependencies"

    static var allCases: [UtilityID] {
        UtilityCatalog.tools.map(\.id)
    }

    init?(rawValue: String) {
        guard UtilityCatalog.tools.contains(where: { $0.id.rawValue == rawValue }) else { return nil }
        self.rawValue = rawValue
    }

    init(stringLiteral value: String) {
        self.rawValue = value
    }

    var tool: UtilityTool {
        UtilityCatalog.tool(for: self)
    }

    var title: String {
        tool.title
    }

    var systemImage: String {
        tool.systemImage
    }

    var searchPrompt: String {
        tool.filterPrompt
    }
}
