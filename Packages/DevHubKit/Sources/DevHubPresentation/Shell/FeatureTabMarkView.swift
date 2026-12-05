import SwiftUI
import DevHubDomain
import DevHubUI

struct FeatureTabMarkView: View {
    let mark: TabMark

    var body: some View {
        switch mark.kind {
        case .count(let count):
            Text("\(count)")
                .font(Typo.micro)
                .monospacedDigit()
                .foregroundStyle(Color.white)
                .padding(.horizontal, Space.xs)
                .background(mark.tint.color, in: Capsule())
                .contentTransition(.numericText())
                .fixedSize()
        case .pulse:
            StatusDot(color: mark.tint.color, isLive: true)
        case .dot:
            StatusDot(color: mark.tint.color)
        }
    }
}

#Preview {
    HStack(spacing: Space.l) {
        FeatureTabMarkView(mark: TabMark(kind: .count(3), tint: .blue, hint: "3 pull requests wait for your review"))
        FeatureTabMarkView(mark: TabMark(kind: .pulse, tint: .blue, hint: "A build runs"))
        FeatureTabMarkView(mark: TabMark(kind: .dot, tint: .green, hint: "A log stream runs"))
    }
    .padding()
}
