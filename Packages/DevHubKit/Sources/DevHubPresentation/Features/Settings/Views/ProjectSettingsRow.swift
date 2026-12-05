import SwiftUI
import DevHubDomain
import DevHubUI

struct ProjectSettingsRow: View {
    let model: ProjectSettingsRowModel
    @Binding var scheme: String
    @Binding var bundleID: String
    @Binding var developerDir: String
    let xcodeOptions: [XcodeOptionModel]
    let xcodeSummary: String?
    let onRedetect: () -> Void
    let onRemove: () -> Void

    @State private var isConfirmingRemove = false

    private static let schemeWidth: CGFloat = 160

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            HStack(spacing: Space.s) {
                Image(systemName: model.icon)
                    .font(Typo.body)
                    .foregroundStyle(model.iconTint.color)
                    .hint(model.iconHint)
                VStack(alignment: .leading, spacing: Space.xs / 4) {
                    Text(model.name)
                        .font(Typo.rowTitle)
                    Text(model.path)
                        .font(Typo.mono)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .copyOnClick(model.path, label: model.path)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if let tag = model.deviceToolsTag {
                    ModelTag(model: tag)
                }
                IconButton(systemImage: "arrow.triangle.2.circlepath", help: "Find the scheme and bundle ID again in the project files") {
                    onRedetect()
                }
                IconButton(systemImage: "minus.circle", help: model.removeHint, tint: .red) {
                    isConfirmingRemove = true
                }
                .disabled(model.canRemove == false)
            }
            HStack(spacing: Space.s) {
                TextField("Scheme", text: $scheme)
                    .frame(width: Self.schemeWidth)
                    .hint("The scheme Build & Run starts with. The run bar can switch it.")
                TextField("Bundle ID", text: $bundleID)
                    .font(Typo.mono)
                    .hint("Used to uninstall and launch the app on simulators")
            }
            .textFieldStyle(.roundedBorder)
            .controlSize(.small)
            HStack(spacing: Space.s) {
                Picker("Xcode", selection: $developerDir) {
                    ForEach(xcodeOptions) { option in
                        Text(option.title).tag(option.id)
                    }
                }
                .fixedSize()
                .hint(XcodeOptionMapper.hint)
                if let xcodeSummary {
                    Text(xcodeSummary)
                        .font(Typo.meta)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .hintWhenTruncated(xcodeSummary)
                }
            }
            .controlSize(.small)
            if isConfirmingRemove {
                InlineConfirmation(
                    model.removeQuestion,
                    confirmTitle: "Remove",
                    confirmRole: .destructive,
                    systemImage: nil,
                    onCancel: { isConfirmingRemove = false },
                    onConfirm: {
                        isConfirmingRemove = false
                        onRemove()
                    }
                )
            }
        }
    }
}

#Preview {
    PanelCard {
        ProjectSettingsRow(
            model: .preview,
            scheme: .constant("ExampleApp"),
            bundleID: .constant("com.example.app"),
            developerDir: .constant(""),
            xcodeOptions: [XcodeOptionModel(id: "", title: "Default · Xcode 26.1 · Xcode.app"), .preview],
            xcodeSummary: "Builds use the Xcode of xcode-select: Xcode 26.1 · Xcode.app",
            onRedetect: {},
            onRemove: {}
        )
    }
    .padding()
    .previewEnvironment()
}
