import SwiftUI

package struct StableHeight<Content: View>: View {
    private let content: Content

    @State private var height: CGFloat?

    package init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    package var body: some View {
        if let height {
            Color.clear
                .frame(height: height)
                .overlay(alignment: .top) {
                    measured
                }
        } else {
            measured
        }
    }

    private var measured: some View {
        content
            .fixedSize(horizontal: false, vertical: true)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { newHeight in
                guard newHeight != height else { return }
                height = newHeight
            }
    }
}

#Preview {
    VStack(alignment: .leading) {
        StableHeight {
            TextField("Comment…", text: .constant("A long comment that wraps"), axis: .vertical)
                .lineLimit(2...8)
        }
        Text("Below")
    }
    .padding()
    .frame(width: 320)
}
