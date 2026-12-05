import SwiftUI
import DevHubDomain
import DevHubUI

struct DoctorRow<Trailing: View>: View {
    @Environment(Toaster.self) private var toaster

    let model: DoctorRowModel
    @ViewBuilder let trailing: () -> Trailing

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s + 2) {
            Image(systemName: model.icon)
                .font(Typo.body)
                .foregroundStyle(model.stateTint.color)
            VStack(alignment: .leading, spacing: Space.xs / 2) {
                HStack(spacing: Space.s - 2) {
                    Text(model.name)
                        .font(Typo.body.monospaced().weight(.medium))
                    Text(model.stateText)
                        .font(Typo.meta)
                        .foregroundStyle(model.stateTint.color)
                }
                Text(model.purpose)
                    .font(Typo.meta)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                if let path = model.path {
                    Text(path)
                        .font(Typo.mono)
                        .foregroundStyle(.secondary)
                        .copyOnClick(path, label: "path")
                }
            }
            Spacer(minLength: Space.s)
            if let command = model.installCommand {
                Button("Copy Command", systemImage: "doc.on.doc") {
                    toaster.copy(command, label: command)
                }
                .controlSize(.small)
                .fixedSize()
                .hint(command)
            }
            trailing()
        }
    }
}

#Preview {
    DoctorRow(model: .preview) {}
        .padding()
        .previewEnvironment()
}
