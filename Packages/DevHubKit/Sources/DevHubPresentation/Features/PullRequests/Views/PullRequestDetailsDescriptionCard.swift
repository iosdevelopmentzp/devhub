import SwiftUI
import DevHubUI

struct PullRequestDetailsDescriptionCard: View {
    let description: AttributedString?
    let explain: PullRequestExplainModel
    let actions: PullRequestDetailActions

    var body: some View {
        SectionCard("Description", systemImage: "text.alignleft", count: nil, isExpanded: nil) {
            HStack(spacing: Space.s) {
                if explain.text != nil {
                    Button("Hide", action: actions.hideExplanation)
                        .buttonStyle(LinkButtonStyle(.secondary))
                        .fixedSize()
                        .hint("Hide the explanation")
                }
                AIWriteButton(model: explain.button, onPick: actions.explain, onStop: actions.stopExplain)
            }
        } content: {
            VStack(alignment: .leading, spacing: Space.m) {
                if let description {
                    ExpandableText(description, lineLimit: 12)
                        .font(Typo.body)
                        .lineSpacing(Typo.bodyLineSpacing)
                        .frame(maxWidth: Space.readingMaxWidth, alignment: .leading)
                } else {
                    Text("No description")
                        .font(Typo.meta)
                        .foregroundStyle(.secondary)
                }
                if let text = explain.text {
                    ExpandableText(text, lineLimit: 14)
                        .font(Typo.body)
                        .lineSpacing(Typo.bodyLineSpacing)
                        .textSelection(.enabled)
                        .frame(maxWidth: Space.readingMaxWidth, alignment: .leading)
                        .padding(Space.m)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Theme.accentSoft, in: RoundedRectangle(cornerRadius: Radius.small, style: .continuous))
                }
            }
        }
    }
}

#Preview {
    PullRequestDetailsDescriptionCard(description: AttributedString("Adds paid calls.\n\nTicket: ABC-2324"), explain: .preview, actions: .preview)
        .previewEnvironment()
        .padding()
        .frame(width: 640)
}
