import SwiftUI
import DevHubDomain
import DevHubUI

struct UtilityContent: View {
    let id: UtilityID

    var body: some View {
        id.tool.makeView()
    }
}

#Preview {
    UtilityContent(id: .compressVideo)
        .previewEnvironment()
}
