import SwiftUI
import DevHubDomain
import DevHubUI

struct SettingsRow<Control: View>: View {
    private let title: String
    private let detail: String?
    private let control: Control

    init(_ title: String, detail: String?, @ViewBuilder control: () -> Control) {
        self.title = title
        self.detail = detail
        self.control = control()
    }

    var body: some View {
        HStack(alignment: .center, spacing: Space.m) {
            VStack(alignment: .leading, spacing: Space.xs / 2) {
                Text(title)
                    .font(Typo.body)
                if let detail {
                    Text(detail)
                        .font(Typo.meta)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            control
        }
    }
}

#Preview {
    VStack {
        SettingsRow("Window", detail: "Panel or window") {
            Text("Menu bar panel")
        }
        SettingsRow("Version", detail: nil) {
            Text("1.0")
                .foregroundStyle(.secondary)
        }
    }
    .padding()
    .frame(width: 640)
}
