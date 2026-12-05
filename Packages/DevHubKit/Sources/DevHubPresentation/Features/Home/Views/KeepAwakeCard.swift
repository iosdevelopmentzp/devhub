import SwiftUI
import DevHubUI

struct KeepAwakeCard: View {
    let model: KeepAwakeCardModel
    let toggle: () -> Void
    let toggleDisplay: () -> Void

    var body: some View {
        PanelCard {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 10) {
                    IconTile(systemImage: model.systemImage, tint: model.tint.color, size: 28)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(model.title)
                            .font(.callout.weight(.semibold))
                        Text(model.subtitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .hintWhenTruncated(model.subtitle)
                    }
                    Spacer(minLength: 0)
                    Toggle(model.title, isOn: binding(model.isActive, toggle))
                        .toggleStyle(.switch)
                        .controlSize(.small)
                        .labelsHidden()
                }
                HStack(spacing: 10) {
                    Image(systemName: "display")
                        .foregroundStyle(.secondary)
                        .frame(width: 28)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(model.displayTitle)
                            .font(.caption.weight(.medium))
                        Text(model.displayNote)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .hintWhenTruncated(model.displayNote)
                    }
                    Spacer(minLength: 0)
                    Toggle(model.displayTitle, isOn: binding(model.keepsDisplayOn, toggleDisplay))
                        .toggleStyle(.switch)
                        .controlSize(.mini)
                        .labelsHidden()
                }
            }
        }
    }

    private func binding(_ value: Bool, _ action: @escaping () -> Void) -> Binding<Bool> {
        Binding(
            get: { value },
            set: { _ in action() }
        )
    }
}

#Preview {
    KeepAwakeCard(model: .preview, toggle: {}, toggleDisplay: {})
        .frame(width: 420)
        .padding()
}
