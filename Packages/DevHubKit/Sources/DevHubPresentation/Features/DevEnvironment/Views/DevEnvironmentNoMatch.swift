import SwiftUI
import DevHubDomain
import DevHubUI

struct DevEnvironmentNoMatch: View {
    let filterText: String

    var body: some View {
        Text(filterText.isEmpty ? "Nothing here." : "Nothing matches \"\(filterText)\".")
            .font(Typo.label)
            .foregroundStyle(.secondary)
    }
}

#Preview {
    DevEnvironmentNoMatch(filterText: "ruby")
        .padding()
}
