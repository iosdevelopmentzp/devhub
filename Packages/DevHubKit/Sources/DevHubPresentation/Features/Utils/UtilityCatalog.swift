import SwiftUI
import DevHubDomain
import DevHubUI

enum UtilityCatalog {
    static let tools: [UtilityTool] = [
        UtilityTool(id: .compressVideo, title: "Compress Video", systemImage: "film", filterPrompt: "Filter videos") { VideoCompressionView() },
        UtilityTool(id: .tickets, title: "Tickets", systemImage: "ticket", filterPrompt: "Filter tickets") { TicketsView() },
        UtilityTool(id: .disk, title: "Disk", systemImage: "internaldrive", filterPrompt: "Filter folders") { DiskCleanupView() },
        UtilityTool(id: .ports, title: "Ports", systemImage: "network", filterPrompt: "Filter ports") { ListeningPortsView() },
        UtilityTool(id: .environment, title: "Environment", systemImage: "wrench.and.screwdriver", filterPrompt: "Filter tools and folders") { DevEnvironmentView() },
        UtilityTool(id: .clipboard, title: "Clipboard", systemImage: "doc.on.clipboard", filterPrompt: "Filter the clipboard history") { ClipboardView() },
        UtilityTool(id: .dependencies, title: "Dependencies", systemImage: "shippingbox", filterPrompt: "Filter packages") { ProjectDependenciesView() }
    ]

    static func tool(for id: UtilityID) -> UtilityTool {
        guard let tool = toolsByID[id] else {
            preconditionFailure("No utility registered for \(id.rawValue)")
        }
        return tool
    }

    private static let toolsByID = Dictionary(uniqueKeysWithValues: tools.map { ($0.id, $0) })
}
