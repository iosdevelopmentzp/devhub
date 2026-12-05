import SwiftUI
import DevHubDomain
import DevHubUI

struct OperationCard: View {
    @Environment(Toaster.self) private var toaster

    let model: OperationCardModel
    let onRetry: () -> Void
    let onStop: () -> Void
    let onToggleOutput: () -> Void
    let onDismiss: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s - 2) {
            header
            if let fraction = model.fraction {
                ProgressView(value: fraction)
                    .controlSize(.small)
            }
            if model.steps.isEmpty == false {
                steps
            }
            if let line = model.liveLine {
                Text(line)
                    .font(Typo.mono)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .hintWhenTruncated(line)
            }
            if model.message != nil || model.digest.isEmpty == false {
                failure
            }
            if let output = model.fullOutput {
                fullOutput(output)
            }
            buttons
        }
        .padding(Space.s)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(model.tint.color.opacity(0.06), in: RoundedRectangle(cornerRadius: Radius.row, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Radius.row, style: .continuous).strokeBorder(model.tint.color.opacity(0.25)))
    }

    private var header: some View {
        HStack(spacing: Space.s - 2) {
            if model.isRunning {
                ProgressView()
                    .controlSize(.mini)
            } else {
                Image(systemName: model.icon)
                    .foregroundStyle(model.tint.color)
            }
            Text(model.title)
                .font(Typo.meta.weight(.semibold))
                .lineLimit(1)
                .truncationMode(.middle)
                .hintWhenTruncated(model.title)
            Spacer(minLength: 4)
            if model.isRunning {
                if let detail = model.detail {
                    Text(detail)
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
                Text(model.startedAt, style: .timer)
                    .monospacedDigit()
            } else if let detail = model.detail {
                Text(detail)
            }
            if model.canStop {
                IconButton(systemImage: "stop.fill", help: "Stop", tint: .red, action: onStop)
            }
            if model.canDismiss {
                IconButton(systemImage: "xmark", help: "Hide this result", action: onDismiss)
            }
        }
        .font(Typo.meta)
        .foregroundStyle(.secondary)
    }

    private var steps: some View {
        VStack(alignment: .leading, spacing: Space.xs / 2) {
            if model.hiddenStepCount > 0 {
                Text(CountText.count(model.hiddenStepCount, "earlier step", "earlier steps"))
                    .font(Typo.meta)
                    .foregroundStyle(.tertiary)
            }
            ForEach(model.steps) { step in
                HStack(spacing: Space.s - 2) {
                    if step.isRunning {
                        ProgressView()
                            .controlSize(.mini)
                            .frame(width: 12)
                    } else {
                        Image(systemName: step.icon)
                            .foregroundStyle(step.tint.color)
                            .frame(width: 12)
                    }
                    Text(step.command)
                        .font(Typo.mono)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .hintWhenTruncated(step.command)
                    Spacer(minLength: 4)
                    if let duration = step.duration {
                        Text(duration)
                            .font(Typo.meta)
                            .foregroundStyle(.secondary)
                    }
                }
                .font(Typo.meta)
            }
        }
    }

    private var failure: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            if let message = model.message {
                Text(message)
                    .font(Typo.meta)
                    .foregroundStyle(Tint.red.color)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let failedStep = model.failedStep, model.message == nil {
                Text(failedStep)
                    .font(Typo.mono)
                    .foregroundStyle(model.tint.color)
                    .textSelection(.enabled)
            }
            if model.digest.isEmpty == false {
                VStack(alignment: .leading, spacing: Space.xs / 2) {
                    ForEach(Array(model.digest.enumerated()), id: \.offset) { _, line in
                        Text(line)
                            .font(Typo.mono)
                            .textSelection(.enabled)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(Space.s - 2)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: Radius.small, style: .continuous))
            }
        }
    }

    private func fullOutput(_ output: String) -> some View {
        ScrollView {
            Text(output)
                .font(Typo.mono)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(Space.s - 2)
        }
        .frame(maxHeight: 180)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Radius.small, style: .continuous))
    }

    @ViewBuilder
    private var buttons: some View {
        if model.canRetry || model.errorText != nil || model.hasFullOutput {
            HStack(spacing: Space.m) {
                if model.canRetry {
                    Button("Retry", action: onRetry)
                        .buttonStyle(LinkButtonStyle(.accent, weight: .medium))
                        .fixedSize()
                }
                if let errorText = model.errorText {
                    Button("Copy Error") {
                        toaster.copy(errorText, label: "the error")
                    }
                    .buttonStyle(LinkButtonStyle(.secondary))
                    .fixedSize()
                }
                if model.hasFullOutput {
                    Button(model.isOutputOpen ? "Hide Output" : "Full Output", action: onToggleOutput)
                        .buttonStyle(LinkButtonStyle(.secondary))
                        .fixedSize()
                }
            }
        }
    }
}

#Preview {
    OperationCard(model: .preview, onRetry: {}, onStop: {}, onToggleOutput: {}, onDismiss: {})
        .padding()
        .frame(width: 520)
        .previewEnvironment()
}
