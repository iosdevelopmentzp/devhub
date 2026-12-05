import SwiftUI
import DevHubDomain
import DevHubUI

struct TicketDetailsView: View {
    let model: TicketDetailsModel

    var body: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            SectionCard("Description", systemImage: "text.alignleft") {
                description
            }
            if model.linkCount > 0 {
                SectionCard("Links", systemImage: "link", count: "\(model.linkCount)", isExpanded: nil) {
                    links
                }
            }
            if let time = model.timeText {
                SectionCard("Time", systemImage: "clock") {
                    Text(time)
                        .font(Typo.body)
                        .textSelection(.enabled)
                }
            }
        }
    }

    private var description: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            if let text = model.description {
                ExpandableText(AttributedString(text), lineLimit: 12)
                    .font(Typo.body)
                    .lineSpacing(Typo.bodyLineSpacing)
                    .textSelection(.enabled)
            } else {
                Text("No description")
                    .font(Typo.meta)
                    .foregroundStyle(.secondary)
            }
            if model.hasFacts {
                facts
            }
            if let attachments = model.attachmentsText {
                line(attachments, systemImage: "paperclip")
            }
            if let watchers = model.watchersText {
                line(watchers, systemImage: model.isWatching ? "eye.fill" : "eye")
            }
        }
    }

    private var facts: some View {
        FlowLayout(spacing: Space.s + 2) {
            ForEach(model.facts, id: \.self) { fact in
                Text(fact)
                    .font(Typo.meta)
                    .foregroundStyle(.secondary)
            }
            if let due = model.dueTag {
                ModelTag(model: due, isPlain: true)
            }
            ForEach(model.labels, id: \.self) { label in
                PlainTag(label, systemImage: "tag")
                    .hint("Label")
            }
            ForEach(model.components, id: \.self) { component in
                PlainTag(component, systemImage: "square.stack.3d.up")
                    .hint("Component")
            }
            ForEach(model.fixVersions, id: \.self) { version in
                PlainTag(version, systemImage: "shippingbox")
                    .hint("Fix version")
            }
        }
    }

    private var links: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            if let parent = model.parent {
                group("Parent") {
                    TicketLinkRow(model: parent)
                }
            }
            if model.subtasks.isEmpty == false {
                group("Sub-tasks") {
                    ForEach(model.subtasks) { TicketLinkRow(model: $0) }
                }
            }
            if model.links.isEmpty == false {
                group("Linked tickets") {
                    ForEach(model.links) { TicketLinkRow(model: $0) }
                }
            }
        }
    }

    private func group(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: Space.s - 2) {
            Text(title)
                .font(Typo.label.weight(.semibold))
                .foregroundStyle(.secondary)
            content()
        }
    }

    private func line(_ text: String, systemImage: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s - 2) {
            Image(systemName: systemImage)
                .font(Typo.meta)
                .foregroundStyle(.secondary)
            Text(text)
                .font(Typo.meta)
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .textSelection(.enabled)
        }
    }
}

#Preview {
    ScrollView {
        TicketDetailsView(model: .preview)
            .padding()
    }
    .frame(width: 640, height: 700)
    .background(Theme.surface)
    .previewEnvironment()
}
