import SwiftUI
import DevHubDomain
import DevHubUI

struct SettingsToggleRow: View {
    private let title: String
    private let detail: String?
    @Binding private var isOn: Bool

    init(_ title: String, detail: String?, isOn: Binding<Bool>) {
        self.title = title
        self.detail = detail
        self._isOn = isOn
    }

    var body: some View {
        SettingsRow(title, detail: detail) {
            Toggle(title, isOn: $isOn)
                .toggleStyle(.switch)
                .labelsHidden()
                .controlSize(.small)
        }
    }
}

#Preview {
    VStack {
        SettingsToggleRow("Launch at login", detail: nil, isOn: .constant(true))
        SettingsToggleRow("Emoji in titles", detail: "A sign before the title shows the result.", isOn: .constant(false))
    }
    .padding()
    .frame(width: 640)
}
