import SwiftUI
import DevHubUI

struct MergeConfirmation: View {
    let kind: PullRequestActionModel.Kind
    let model: PullRequestRowModel
    let onCancel: () -> Void
    let onMerge: (_ kind: PullRequestActionModel.Kind, _ squash: Bool, _ removeSourceBranch: Bool) -> Void

    @State private var squash: Bool
    @State private var removeSourceBranch: Bool

    init(
        kind: PullRequestActionModel.Kind,
        model: PullRequestRowModel,
        onCancel: @escaping () -> Void,
        onMerge: @escaping (_ kind: PullRequestActionModel.Kind, _ squash: Bool, _ removeSourceBranch: Bool) -> Void
    ) {
        self.kind = kind
        self.model = model
        self.onCancel = onCancel
        self.onMerge = onMerge
        _squash = State(initialValue: model.squashByDefault)
        _removeSourceBranch = State(initialValue: model.removeSourceBranchByDefault)
    }

    var body: some View {
        InlineConfirmation(
            kind == .mergeWhenPipelinePasses ? model.autoMergeTitle : model.mergeTitle,
            confirmTitle: "Merge",
            confirmRole: nil,
            systemImage: "arrow.triangle.merge",
            tint: .purple,
            onCancel: onCancel,
            onConfirm: { onMerge(kind, squash, removeSourceBranch) }
        ) {
            Toggle("Squash", isOn: $squash)
                .toggleStyle(.checkbox)
                .font(Typo.meta)
            Toggle("Delete source branch", isOn: $removeSourceBranch)
                .toggleStyle(.checkbox)
                .font(Typo.meta)
        }
    }
}

#Preview {
    MergeConfirmation(kind: .merge, model: .preview, onCancel: {}, onMerge: { _, _, _ in })
        .padding()
}
