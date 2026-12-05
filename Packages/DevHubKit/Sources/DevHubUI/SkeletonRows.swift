import SwiftUI

package struct SkeletonRows: View {
    private let count: Int

    private static let titleWidths: [CGFloat] = [180, 140, 220, 160, 120, 200]
    private static let metaWidths: [CGFloat] = [110, 90, 130, 70, 100, 80]
    private static let pulseOpacities: [Double] = [1, 0.45]
    private static let iconSide: CGFloat = 28
    private static let barRadius: CGFloat = 3

    package init(count: Int = 5) {
        self.count = count
    }

    package var body: some View {
        VStack(spacing: 0) {
            ForEach(0..<count, id: \.self) { index in
                row(index)
                Divider()
                    .padding(.leading, 56)
            }
        }
        .frame(maxWidth: .infinity, alignment: .top)
        .phaseAnimator(Self.pulseOpacities) { content, opacity in
            content.opacity(opacity)
        } animation: { _ in
            Motion.pulse
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Loading")
    }

    private func row(_ index: Int) -> some View {
        HStack(spacing: Space.m) {
            RoundedRectangle(cornerRadius: Radius.small, style: .continuous)
                .frame(width: Self.iconSide, height: Self.iconSide)
            VStack(alignment: .leading, spacing: Space.s - 2) {
                RoundedRectangle(cornerRadius: Self.barRadius, style: .continuous)
                    .frame(width: Self.titleWidths[index % Self.titleWidths.count], height: 10)
                RoundedRectangle(cornerRadius: Self.barRadius, style: .continuous)
                    .frame(width: Self.metaWidths[index % Self.metaWidths.count], height: 8)
            }
            Spacer(minLength: 0)
        }
        .foregroundStyle(Theme.divider)
        .padding(.horizontal, Space.gutter)
        .padding(.vertical, Space.s + 2)
    }
}

#Preview {
    SkeletonRows()
        .frame(width: 480, height: 320, alignment: .top)
        .background(Theme.surface)
}
