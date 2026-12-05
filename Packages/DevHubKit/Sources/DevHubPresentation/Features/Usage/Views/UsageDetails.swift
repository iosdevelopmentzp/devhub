import SwiftUI
import DevHubDomain
import DevHubUI

struct UsageDetails: View {
    @Environment(AppActions.self) private var appActions

    let providers: [UsageProviderModel]
    let isRefreshing: Bool
    let onRefresh: () -> Void

    static let width: CGFloat = 340
    private static let percentWidth: CGFloat = 36

    var body: some View {
        VStack(alignment: .leading, spacing: Space.m) {
            HStack(spacing: Space.s) {
                Text("Usage today")
                    .font(Typo.rowTitle)
                Spacer(minLength: Space.s)
                if isRefreshing {
                    ProgressView()
                        .controlSize(.mini)
                } else {
                    Button("Refresh", systemImage: "arrow.clockwise", action: onRefresh)
                        .buttonStyle(LinkButtonStyle(.secondary))
                }
            }
            ForEach(providers) { provider in
                section(provider)
            }
        }
        .padding(Space.m)
        .frame(width: Self.width, alignment: .leading)
    }

    private func section(_ provider: UsageProviderModel) -> some View {
        VStack(alignment: .leading, spacing: Space.s) {
            HStack(spacing: Space.s) {
                Text(provider.title)
                    .font(Typo.label.weight(.semibold))
                if let summary = provider.summary {
                    ModelTag(model: summary.planTag)
                }
                Spacer(minLength: Space.s)
                Button("Open Usage", systemImage: "arrow.up.forward.square") {
                    appActions.open(provider.usageURL)
                }
                .buttonStyle(LinkButtonStyle(.secondary))
            }
            if let summary = provider.summary {
                ForEach(summary.meters) { meter in
                    meterRow(meter)
                }
                if let note = summary.note {
                    Text(note)
                        .font(Typo.meta)
                        .foregroundStyle(.secondary)
                }
                Text(summary.updatedText)
                    .font(Typo.meta)
                    .foregroundStyle(.secondary)
            } else if provider.error == nil {
                Text(provider.loadingText)
                    .font(Typo.meta)
                    .foregroundStyle(.secondary)
            }
            if let error = provider.error {
                Label(error, systemImage: "exclamationmark.triangle.fill")
                    .font(Typo.meta)
                    .foregroundStyle(Tint.orange.color)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func meterRow(_ meter: UsageMeterModel) -> some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            HStack(spacing: Space.s) {
                Text(meter.title)
                    .font(Typo.meta)
                Spacer(minLength: Space.s)
                Text(meter.resetText)
                    .font(Typo.meta)
                    .foregroundStyle(.secondary)
                Text(meter.percentText)
                    .font(Typo.meta.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(meter.levelTint?.color ?? .accentColor)
                    .frame(width: Self.percentWidth, alignment: .trailing)
            }
            UsageBar(model: meter)
        }
    }
}

#Preview {
    UsageDetails(providers: [.preview], isRefreshing: false, onRefresh: {})
        .previewEnvironment()
}
