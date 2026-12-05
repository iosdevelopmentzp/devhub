import SwiftUI
import DevHubDomain
import DevHubUI

struct UsageChip: View {
    @Environment(UsageStore.self) private var store
    @Environment(SettingsStore.self) private var settings

    @State private var isOpen = false
    @State private var isHovered = false

    private static let barHeight: CGFloat = 2

    var body: some View {
        let providers = UsageProviderMapper.models(
            claude: store.usage,
            claudeError: store.error,
            copilot: store.copilot,
            copilotError: store.copilotError,
            providers: settings.values.usageProviders,
            now: .now
        )
        if let model = UsageChipMapper.model(for: providers, isRefreshing: store.isRefreshing, isShown: settings.values.showUsageStrip) {
            Button {
                isOpen.toggle()
            } label: {
                label(model)
            }
            .buttonStyle(.plain)
            .onHover { isHovered = $0 }
            .hint(model.hint)
            .popover(isPresented: $isOpen, arrowEdge: .bottom) {
                UsageDetails(providers: providers, isRefreshing: store.isRefreshing, onRefresh: refresh)
            }
        }
    }

    private func label(_ model: UsageChipModel) -> some View {
        HStack(spacing: Space.xs) {
            if model.showsWarning {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(Tint.orange.color)
            }
            Text(model.text)
                .monospacedDigit()
                .lineLimit(1)
        }
        .font(Typo.meta.weight(.medium))
        .foregroundStyle(.secondary)
        .fixedSize()
        .padding(.bottom, Self.barHeight + Space.xs / 2)
        .overlay(alignment: .bottom) {
            bar(model)
        }
        .padding(.horizontal, Space.s)
        .padding(.vertical, Space.xs)
        .background(isHovered || isOpen ? Theme.hover : Theme.subtle, in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous))
        .contentShape(Rectangle())
    }

    private func bar(_ model: UsageChipModel) -> some View {
        Capsule()
            .fill(Theme.divider)
            .frame(height: Self.barHeight)
            .overlay(alignment: .leading) {
                if let fraction = model.fraction {
                    Capsule()
                        .fill(model.barTint?.color ?? .accentColor)
                        .scaleEffect(x: min(max(fraction, 0), 1), y: 1, anchor: .leading)
                }
            }
    }

    private func refresh() {
        Task { await store.refresh() }
    }
}

#Preview {
    UsageChip()
        .padding()
        .previewEnvironment()
}
