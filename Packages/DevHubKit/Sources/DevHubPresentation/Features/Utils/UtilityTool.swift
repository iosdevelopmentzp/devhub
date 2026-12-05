import SwiftUI
import DevHubDomain
import DevHubUI

struct UtilityTool: Identifiable {
    let id: UtilityID
    let title: String
    let systemImage: String
    let filterPrompt: String
    let makeView: () -> AnyView

    init<Content: View>(
        id: UtilityID,
        title: String,
        systemImage: String,
        filterPrompt: String,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.id = id
        self.title = title
        self.systemImage = systemImage
        self.filterPrompt = filterPrompt
        self.makeView = { AnyView(content()) }
    }
}
