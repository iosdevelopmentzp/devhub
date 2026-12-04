import SwiftUI
import DevHubDomain
import DevHubUI

struct UtilityContent: View {
    let id: UtilityID

    var body: some View {
        switch id {
        case .compressVideo:
            VideoCompressionView()
        case .tickets:
            TicketsView()
        case .disk:
            DiskCleanupView()
        }
    }
}

#Preview {
    UtilityContent(id: .compressVideo)
        .previewEnvironment()
}
