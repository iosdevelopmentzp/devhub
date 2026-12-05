import SwiftUI
import DevHubDomain
import DevHubUI

struct SettingsSection<Trailing: View, Content: View>: View {
    private let title: String
    private let footer: String?
    private let trailing: Trailing
    private let content: Content

    init(_ title: String, footer: String?, @ViewBuilder trailing: () -> Trailing, @ViewBuilder content: () -> Content) {
        self.title = title
        self.footer = footer
        self.trailing = trailing()
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            SectionHeader(title) {
                trailing
            }
            .padding(.horizontal, Space.xs)
            PanelCard {
                VStack(alignment: .leading, spacing: Space.s + 2) {
                    Group(subviews: content) { subviews in
                        ForEach(Array(subviews.enumerated()), id: \.element.id) { index, subview in
                            if index > 0 {
                                Divider()
                            }
                            subview
                        }
                    }
                }
            }
            if let footer {
                Text(footer)
                    .font(Typo.meta)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, Space.xs)
            }
        }
    }
}

extension SettingsSection where Trailing == EmptyView {
    init(_ title: String, footer: String?, @ViewBuilder content: () -> Content) {
        self.init(title, footer: footer) {
            EmptyView()
        } content: {
            content()
        }
    }
}

#Preview {
    SettingsSection("General", footer: "A line under the card.") {
        SettingsToggleRow("Launch at login", detail: nil, isOn: .constant(true))
        SettingsRow("Window", detail: "Panel or window") {
            Text("Menu bar panel")
        }
    }
    .padding()
    .frame(width: 640)
    .background(Theme.base)
    .previewEnvironment()
}
