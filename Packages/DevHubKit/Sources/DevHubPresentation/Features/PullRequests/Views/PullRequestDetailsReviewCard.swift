import SwiftUI
import DevHubDomain
import DevHubUI

struct PullRequestDetailsReviewCard: View {
    let lines: [PullRequestReviewLineModel]
    let people: PullRequestPeopleModel?
    let actions: PullRequestDetailActions

    private static let avatarSide: CGFloat = 20

    var body: some View {
        SectionCard("Review", systemImage: "person.2", count: nil, isExpanded: nil) {
            if let people {
                menus(people)
            }
        } content: {
            if lines.isEmpty {
                Text("Nobody reviewed yet")
                    .font(Typo.meta)
                    .foregroundStyle(.secondary)
            } else {
                Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: Space.m, verticalSpacing: Space.s) {
                    ForEach(lines) { line in
                        GridRow {
                            Text(line.title)
                                .font(Typo.meta)
                                .foregroundStyle(.secondary)
                                .gridColumnAlignment(.leading)
                            FlowLayout(spacing: Space.m) {
                                if let emptyText = line.emptyText {
                                    Text(emptyText)
                                        .font(Typo.meta)
                                        .foregroundStyle(.secondary)
                                }
                                ForEach(line.people) { person in
                                    personView(person)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }
            }
        }
    }

    private func personView(_ person: PullRequestReviewLineModel.Person) -> some View {
        HStack(spacing: Space.xs + 1) {
            Avatar(name: person.avatarName, size: Self.avatarSide)
            Text(person.name)
                .font(Typo.label.weight(.medium))
                .lineLimit(1)
            Image(systemName: person.systemImage)
                .font(Typo.micro)
                .foregroundStyle(person.tint.color)
        }
        .fixedSize()
        .hint(person.hint)
    }

    private func menus(_ people: PullRequestPeopleModel) -> some View {
        HStack(spacing: Space.m) {
            ForEach(people.menus) { menu in
                Menu {
                    if let emptyText = menu.emptyText {
                        Text(emptyText)
                    }
                    ForEach(menu.options) { option in
                        personToggle(option, role: menu.id)
                    }
                    if menu.teams.isEmpty == false {
                        Divider()
                        ForEach(menu.teams) { option in
                            personToggle(option, role: menu.id)
                        }
                    }
                } label: {
                    Label(menu.title, systemImage: menu.icon)
                        .font(Typo.label)
                }
                .menuStyle(.borderlessButton)
                .fixedSize()
                .hint(menu.hint)
            }
            if people.isBusy {
                ProgressView()
                    .controlSize(.mini)
            }
        }
        .controlSize(.small)
        .disabled(people.isBusy)
    }

    private func personToggle(_ option: PullRequestPeopleModel.Option, role: PullRequestPersonRole) -> some View {
        Toggle(option.title, isOn: Binding(
            get: { option.isSelected },
            set: { _ in actions.togglePerson(option.id, role) }
        ))
    }
}

#Preview {
    PullRequestDetailsReviewCard(lines: [.preview], people: .preview, actions: .preview)
        .previewEnvironment()
        .padding()
        .frame(width: 640)
}
