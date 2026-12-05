import SwiftUI
import DevHubDomain
import DevHubUI

struct ScriptHintCard: View {
    private let example = """
    #!/bin/zsh
    # devhub: title = Regenerate resources
    # devhub: subtitle = What it does in one line
    # devhub: icon = wand.and.stars
    # devhub: tint = purple
    # devhub: input = target, Target, choice, App|Widget
    # devhub: placements = home.scripts, git.pills
    # devhub: confirm = Continue?
    # devhub: refresh = git
    echo '@devhub {"progress": "Step 1 of 2", "fraction": 0.5}'
    """

    var body: some View {
        PanelCard {
            VStack(alignment: .leading, spacing: Space.s) {
                Label("Add your own", systemImage: "lightbulb")
                    .font(Typo.rowTitle)
                Text("Any executable file in .devhub/scripts becomes a card here: in the project, in ~/.devhub/projects/<folder> or in ~/.devhub. Header lines in the first 20 lines set the title, inputs and placements. Run chmod +x on the file. Print @devhub lines to drive the panel: a progress line shows in the operation card at the bottom of the tab and in the footer. See docs/extensions.md.")
                    .font(Typo.meta)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                Text(example)
                    .font(Typo.mono)
                    .padding(Space.s)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.base, in: RoundedRectangle(cornerRadius: Radius.small, style: .continuous))
                    .textSelection(.enabled)
            }
        }
    }
}

#Preview {
    ScriptHintCard()
        .padding()
}
