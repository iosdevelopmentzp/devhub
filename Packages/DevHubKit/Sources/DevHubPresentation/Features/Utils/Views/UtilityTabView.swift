import SwiftUI
import DevHubDomain
import DevHubUI

struct UtilityTabView: View {
    let id: UtilityID

    var body: some View {
        UtilityContent(id: id)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Theme.surface)
    }
}

#Preview {
    UtilityTabView(id: .compressVideo)
        .previewEnvironment()
}
