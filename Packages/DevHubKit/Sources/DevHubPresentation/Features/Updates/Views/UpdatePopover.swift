import SwiftUI
import DevHubUI

struct UpdatePopover: View {
    let model: UpdateIndicatorModel
    let log: String?
    let onAction: () -> Void

    static let width: CGFloat = 380
    static let logHeight: CGFloat = 220

    var body: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            Text(model.title)
                .font(Typo.rowTitle)
            if model.commits.isEmpty == false {
                commitList
            }
            if let failure = model.failure {
                Text(failure)
                    .font(Typo.meta)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if model.showsLog {
                logView
            }
            if let title = model.actionTitle {
                HStack {
                    Spacer()
                    Button(title, action: onAction)
                        .controlSize(.small)
                        .keyboardShortcut(.defaultAction)
                        .fixedSize()
                }
            }
        }
        .padding(Space.m)
        .frame(width: Self.width, alignment: .leading)
    }

    private var commitList: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            ForEach(model.commits) { commit in
                HStack(alignment: .firstTextBaseline, spacing: Space.s) {
                    Text(commit.hash)
                        .font(Typo.mono)
                        .foregroundStyle(.secondary)
                    Text(commit.subject)
                        .font(Typo.meta)
                        .lineLimit(2)
                }
            }
        }
    }

    private var logView: some View {
        ScrollView {
            Text(log ?? "No log yet.")
                .font(Typo.mono)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(Space.s)
        }
        .frame(height: Self.logHeight)
        .background(Theme.surface)
        .clipShape(RoundedRectangle(cornerRadius: Radius.small, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Radius.small, style: .continuous).stroke(Theme.border))
    }
}

#Preview("Available") {
    UpdatePopover(model: .preview, log: nil) {}
}

#Preview("Failed") {
    UpdatePopover(model: .previewFailed, log: "xcodebuild: error: Build failed\n") {}
}
