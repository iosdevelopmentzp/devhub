import SwiftUI

package struct ProgressRing: View {
    private let fraction: Double
    private let tint: Color
    private let size: CGFloat
    private let systemImage: String?

    package init(fraction: Double, tint: Color, size: CGFloat = 16, systemImage: String? = nil) {
        self.fraction = fraction
        self.tint = tint
        self.size = size
        self.systemImage = systemImage
    }

    package var body: some View {
        ZStack {
            Circle()
                .stroke(tint.opacity(0.2), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: min(max(fraction, 0), 1))
                .stroke(tint, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: size * 0.45, weight: .bold))
                    .foregroundStyle(tint)
            }
        }
        .frame(width: size, height: size)
    }

    private var lineWidth: CGFloat {
        max(2, size / 8)
    }
}

#Preview {
    HStack(spacing: Space.m) {
        ProgressRing(fraction: 0.3, tint: .blue)
        ProgressRing(fraction: 0.7, tint: .orange, size: 24)
        ProgressRing(fraction: 1, tint: .green, size: 24, systemImage: "checkmark")
        ProgressRing(fraction: 0.5, tint: .red, size: 32, systemImage: "xmark")
    }
    .padding()
}
