import SwiftUI
import DevHubDomain
import DevHubUI

struct OperationsList: View {
    @Environment(OperationLog.self) private var operations
    @Environment(CommandLog.self) private var commandLog

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Operations")
                    .font(Typo.rowTitle)
                Spacer()
                Button("Clear Finished") {
                    operations.clearFinished()
                }
                .buttonStyle(LinkButtonStyle(.secondary))
                .disabled(operations.records.allSatisfy(\.isRunning))
                .fixedSize()
            }
            .padding(.horizontal, Space.m)
            .padding(.vertical, Space.m)
            Divider()
            if operations.records.isEmpty {
                Text("Git actions, scripts and other commands show here with their steps.")
                    .font(Typo.meta)
                    .foregroundStyle(.secondary)
                    .padding(Space.m)
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: Space.s) {
                        ForEach(operations.newestFirst) { record in
                            OperationCard(
                                model: OperationCardMapper.model(for: record, entries: commandLog.entries),
                                onRetry: { operations.retry(record.id) },
                                onStop: { operations.stop(record.id) },
                                onToggleOutput: { operations.toggleOutput(of: record.id) },
                                onDismiss: { operations.remove(record.id) }
                            )
                        }
                    }
                    .padding(Space.m)
                }
                .frame(maxHeight: 460)
            }
        }
        .frame(width: 460)
        .background(Theme.surface)
    }
}

#Preview {
    OperationsList()
        .previewEnvironment()
}
