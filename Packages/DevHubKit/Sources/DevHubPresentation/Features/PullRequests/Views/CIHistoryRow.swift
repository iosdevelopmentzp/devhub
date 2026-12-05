import SwiftUI
import DevHubUI

struct CIHistoryRow: View {
    let model: CIHistoryRowModel
    let onToggle: () -> Void
    let onToggleTestMessage: (_ testID: String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            HStack(spacing: Space.s - 2) {
                Button(action: onToggle) {
                    Image(systemName: model.isOpen ? "chevron.down" : "chevron.right")
                        .font(Typo.micro)
                        .foregroundStyle(.secondary)
                        .frame(width: Space.m, height: Space.m)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(model.failedJobs.isEmpty)
                .hint(model.toggleHint)
                Text(model.title)
                    .font(Typo.label.weight(.semibold))
                    .lineLimit(1)
                    .hintWhenTruncated(model.title)
                ModelTag(model: model.statusTag)
                if let timeText = model.timeText {
                    Text(timeText)
                        .font(Typo.meta)
                        .foregroundStyle(.secondary)
                }
                Text(model.summaryText)
                    .font(Typo.meta)
                    .foregroundStyle(.secondary)
            }
            if model.isOpen {
                ForEach(model.failedJobs) { job in
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: Space.s - 2) {
                            Image(systemName: "xmark.circle.fill")
                                .font(Typo.meta)
                                .foregroundStyle(.red)
                                .frame(width: Space.l)
                            Text(job.title)
                                .font(Typo.meta)
                                .lineLimit(1)
                                .hintWhenTruncated(job.title)
                        }
                        ForEach(job.tests) { test in
                            FailedTestLine(model: test) {
                                onToggleTestMessage(test.id)
                            }
                            .padding(.leading, Space.xl)
                        }
                    }
                    .padding(.leading, Space.l)
                }
            }
        }
    }
}

#Preview {
    CIHistoryRow(model: .preview, onToggle: {}, onToggleTestMessage: { _ in })
        .padding()
        .frame(width: 560)
        .previewEnvironment()
}
