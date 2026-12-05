import SwiftUI
import DevHubDomain
import DevHubUI

struct HomeKeepAwakeChip: View {
    let model: KeepAwakeCardModel
    let toggle: () -> Void
    let toggleDisplay: () -> Void

    var body: some View {
        Menu {
            Toggle(model.title, isOn: binding(model.isActive, toggle))
            Toggle(model.displayTitle, isOn: binding(model.keepsDisplayOn, toggleDisplay))
            Divider()
            Text(model.displayNote)
        } label: {
            Label(model.chipTitle, systemImage: model.systemImage)
                .font(Typo.label)
        } primaryAction: {
            toggle()
        }
        .menuStyle(.button)
        .buttonStyle(.bordered)
        .tint(model.isAwake ? model.tint.color : nil)
        .controlSize(.small)
        .fixedSize()
        .hint(model.chipHint)
    }

    private func binding(_ value: Bool, _ action: @escaping () -> Void) -> Binding<Bool> {
        Binding(
            get: { value },
            set: { _ in action() }
        )
    }
}

#Preview {
    HStack(spacing: Space.s) {
        HomeKeepAwakeChip(model: .preview, toggle: {}, toggleDisplay: {})
        HomeKeepAwakeChip(model: KeepAwakeCardMapper.model(isActive: false, keepsDisplayOn: false, heldReason: .build), toggle: {}, toggleDisplay: {})
        HomeKeepAwakeChip(model: KeepAwakeCardMapper.model(isActive: false, keepsDisplayOn: false), toggle: {}, toggleDisplay: {})
    }
    .padding(Space.gutter)
}
