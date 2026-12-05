import SwiftUI
import DevHubDomain
import DevHubUI

struct BranchPullRequestTags: View {
    @Environment(AppActions.self) private var appActions

    let model: BranchPullRequestModel

    var body: some View {
        HStack(spacing: Space.s) {
            Button {
                appActions.showPullRequest(iid: model.iid)
            } label: {
                ModelTag(model: model.tag, isPlain: true)
            }
            .buttonStyle(.plain)
            if let pipeline = model.pipelineTag {
                Button {
                    appActions.open(model.pipelineURL)
                } label: {
                    ModelTag(model: pipeline, isPlain: true)
                }
                .buttonStyle(.plain)
            }
            ForEach(model.statusTags, id: \.self) { tag in
                ModelTag(model: tag, isPlain: true)
            }
        }
    }
}

#Preview {
    BranchPullRequestTags(model: .preview)
        .padding()
        .previewEnvironment()
}
