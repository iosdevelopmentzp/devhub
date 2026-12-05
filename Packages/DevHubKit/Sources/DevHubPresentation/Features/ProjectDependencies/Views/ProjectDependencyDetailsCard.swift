import SwiftUI
import DevHubDomain
import DevHubUI

struct ProjectDependencyDetailsCard: View {
    let model: ProjectDependencyDetailsModel
    let onCopy: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: Space.m, verticalSpacing: Space.xs) {
                ForEach(model.facts) { fact in
                    GridRow {
                        label(fact.label)
                        Text(fact.value)
                            .font(fact.isMono ? Typo.mono : Typo.label)
                            .lineLimit(1)
                            .truncationMode(.middle)
                            .copyOnClick(fact.value, label: fact.label)
                    }
                }
            }
            block("Named in", lines: model.files, isMono: true)
            block("Used by", lines: model.paths, isMono: false)
            if let note = model.pathsNote {
                Text(note)
                    .font(Typo.meta)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(Space.m)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(CardBackground())
    }

    private func label(_ text: String) -> some View {
        Text(text)
            .font(Typo.label.weight(.semibold))
            .foregroundStyle(.secondary)
    }

    @ViewBuilder
    private func block(_ title: String, lines: [String], isMono: Bool) -> some View {
        if lines.isEmpty == false {
            VStack(alignment: .leading, spacing: Space.xs) {
                label(title)
                ForEach(lines, id: \.self) { line in
                    Text(line)
                        .font(isMono ? Typo.mono : Typo.label)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .hintWhenTruncated(line)
                        .contextMenu {
                            Button("Copy") { onCopy(line) }
                        }
                }
            }
        }
    }
}

#Preview {
    ProjectDependencyDetailsCard(model: .preview, onCopy: { _ in })
        .padding()
        .frame(width: 640)
        .background(Theme.surface)
        .previewEnvironment()
}
