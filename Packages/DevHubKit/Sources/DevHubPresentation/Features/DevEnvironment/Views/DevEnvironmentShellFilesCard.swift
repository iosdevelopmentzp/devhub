import SwiftUI
import DevHubDomain
import DevHubUI

struct DevEnvironmentShellFilesCard: View {
    let rows: [DevEnvironmentShellFileModel]?
    let onOpen: (String) -> Void
    let onCopyPath: (String) -> Void

    var body: some View {
        SectionCard("Shell Files", systemImage: "doc.text", count: rows.map { "\($0.count)" }, isExpanded: nil) {
            VStack(alignment: .leading, spacing: Space.s) {
                Text("The files that the shell reads when a terminal window opens, in this order. Only the lines that change PATH or load another file are shown; the rest can hold passwords and stays hidden.")
                    .font(Typo.label)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                if let rows {
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(rows) { row in
                            DevEnvironmentShellFileRow(model: row, onOpen: onOpen, onCopyPath: onCopyPath)
                            Divider()
                        }
                    }
                } else {
                    SkeletonRows(count: 3)
                }
            }
        }
    }
}

#Preview {
    DevEnvironmentShellFilesCard(rows: [.preview], onOpen: { _ in }, onCopyPath: { _ in })
        .padding()
        .frame(width: 640)
}
