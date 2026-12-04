import SwiftUI
import DevHubDomain
import DevHubUI

struct DiskUsageBar: View {
    let segments: [DiskUsageSegmentModel]

    var body: some View {
        GeometryReader { proxy in
            HStack(spacing: 1) {
                ForEach(segments) { segment in
                    Rectangle()
                        .fill(segment.tint.color.opacity(segment.tint == .gray ? 0.45 : 0.9))
                        .frame(width: width(of: segment, in: proxy.size.width))
                }
                Spacer(minLength: 0)
            }
        }
        .frame(height: 8)
        .background(Theme.hover)
        .clipShape(Capsule())
    }

    private func width(of segment: DiskUsageSegmentModel, in total: CGFloat) -> CGFloat {
        guard segment.fraction > 0 else { return 0 }
        return max(total * segment.fraction, 3)
    }
}

#Preview {
    DiskUsageBar(segments: DiskVolumeModel.preview.segments)
        .padding()
        .previewEnvironment()
}
