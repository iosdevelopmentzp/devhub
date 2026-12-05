import SwiftUI

package struct FlowSteps: View {
    private let steps: [FlowStep]
    private let style: FlowStepsStyle
    private let onSelect: ((FlowStep.ID) -> Void)?

    package init(steps: [FlowStep], style: FlowStepsStyle, onSelect: @escaping (FlowStep.ID) -> Void) {
        self.steps = steps
        self.style = style
        self.onSelect = onSelect
    }

    package init(steps: [FlowStep], style: FlowStepsStyle) {
        self.steps = steps
        self.style = style
        self.onSelect = nil
    }

    package var body: some View {
        FlowStepsLayout(style: style, count: steps.count) {
            ForEach(steps) { step in
                selectable(step) {
                    FlowStepCircle(look: .look(for: step), style: style)
                }
                .hint(FlowStepLook.hint(for: step))
            }
            ForEach(steps) { step in
                selectable(step) {
                    label(step)
                }
                .frame(minWidth: 0, minHeight: 0)
                .clipped()
            }
            ForEach(steps.indices.dropLast(), id: \.self) { index in
                Rectangle()
                    .fill(FlowStepLook.look(for: steps[index + 1]).isReached ? Color.secondary.opacity(0.5) : Theme.divider)
            }
        }
    }

    @ViewBuilder
    private func label(_ step: FlowStep) -> some View {
        let look = FlowStepLook.look(for: step)
        let title = Text(step.title)
            .font(Typo.meta.weight(.semibold))
            .foregroundStyle(look.isMuted ? Color.secondary : Color.primary)
        let detail = Text(look.detail)
            .font(Typo.meta)
            .foregroundStyle(look.detailTint.color)
        Group {
            switch style {
            case .regular:
                VStack(spacing: 1) {
                    title
                    if look.detail.isEmpty == false {
                        detail
                    }
                }
                .multilineTextAlignment(.center)
            case .compact, .marks:
                HStack(spacing: Space.xs) {
                    title
                    if look.detail.isEmpty == false {
                        detail
                    }
                }
            }
        }
        .lineLimit(1)
        .fixedSize()
    }

    @ViewBuilder
    private func selectable<Content: View>(_ step: FlowStep, @ViewBuilder content: () -> Content) -> some View {
        if let onSelect {
            Button {
                onSelect(step.id)
            } label: {
                content()
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        } else {
            content()
        }
    }
}

#Preview("Widths") {
    VStack(alignment: .leading, spacing: Space.xl) {
        FlowSteps(steps: FlowStep.previewSteps, style: .regular) { _ in }
            .frame(width: 640)
        FlowSteps(steps: FlowStep.previewSteps, style: .regular) { _ in }
            .frame(width: 300)
        FlowSteps(steps: FlowStep.previewSteps, style: .compact) { _ in }
            .frame(width: 640, alignment: .leading)
        FlowSteps(steps: FlowStep.previewSteps, style: .compact)
            .frame(width: 240, alignment: .leading)
        FlowSteps(steps: FlowStep.previewSteps, style: .marks)
    }
    .padding()
    .frame(width: 700)
    .background(Theme.surface)
}

private extension FlowStep {

    static let previewSteps: [FlowStep] = [
        FlowStep(id: "changes", title: "Changes", detail: "clean", systemImage: "checkmark", tint: .green, state: .done),
        FlowStep(id: "push", title: "Push", detail: "↑1", systemImage: "arrow.up", tint: .blue, state: .attention),
        FlowStep(id: "request", title: "Request", detail: "#1842", systemImage: "arrow.triangle.pull", tint: .blue, state: .current),
        FlowStep(id: "checks", title: "Checks", detail: "2 failed", systemImage: "xmark", tint: .blue, state: .failed),
        FlowStep(id: "review", title: "Review", detail: "", systemImage: "eye", tint: .blue, state: .unknown),
        FlowStep(id: "merge", title: "Merge", detail: "not yet", systemImage: "arrow.triangle.merge", tint: .purple, state: .idle)
    ]
}
