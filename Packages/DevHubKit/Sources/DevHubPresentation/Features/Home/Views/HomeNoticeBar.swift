import SwiftUI
import DevHubDomain
import DevHubUI

struct HomeNoticeBar<Details: View>: View {
    let model: HomeNoticeModel
    let onAction: () -> Void
    let onDismiss: (() -> Void)?
    @ViewBuilder let details: () -> Details

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            HStack(spacing: Space.s) {
                Image(systemName: model.systemImage)
                    .foregroundStyle(model.tint.color)
                Text(model.text)
                    .font(Typo.label)
                    .lineLimit(2)
                    .hintWhenTruncated(model.text)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Button(model.actionTitle, action: onAction)
                    .controlSize(.small)
                    .fixedSize()
                    .hint(model.actionHint)
                if let onDismiss, let dismissHint = model.dismissHint {
                    IconButton(systemImage: "xmark", help: dismissHint, action: onDismiss)
                }
            }
            details()
        }
        .padding(.horizontal, Space.m)
        .padding(.vertical, Space.s)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(model.tint.color.opacity(0.06), in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
    }
}

#Preview {
    VStack(spacing: Space.m) {
        HomeNoticeBar(model: .preview, onAction: {}, onDismiss: {}) {
            EmptyView()
        }
        HomeNoticeBar(model: HomeNoticeMapper.configIssues(count: 2), onAction: {}, onDismiss: nil) {
            Text("project: actions/build.json")
                .font(Typo.mono)
        }
    }
    .padding(Space.gutter)
    .frame(width: 640)
}
