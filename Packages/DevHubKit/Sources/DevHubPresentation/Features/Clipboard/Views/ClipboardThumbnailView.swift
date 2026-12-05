import AppKit
import SwiftUI
import DevHubDomain
import DevHubUI

struct ClipboardThumbnailView: View {
    let id: ClipboardItem.ID
    let load: (ClipboardItem.ID) async -> NSImage?

    @State private var image: NSImage?

    init(id: ClipboardItem.ID, cached: NSImage?, load: @escaping (ClipboardItem.ID) async -> NSImage?) {
        self.id = id
        self.load = load
        _image = State(initialValue: cached)
    }

    static let side: CGFloat = 48

    var body: some View {
        Group {
            if let image {
                Image(nsImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } else {
                Image(systemName: "photo")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(.tertiary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Theme.subtle)
            }
        }
        .frame(width: Self.side, height: Self.side)
        .clipShape(RoundedRectangle(cornerRadius: Radius.control, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: Radius.control, style: .continuous)
                .strokeBorder(Theme.border, lineWidth: 0.5)
        }
        .task(id: id) {
            guard image == nil else { return }
            image = await load(id)
        }
    }
}

#Preview {
    ClipboardThumbnailView(id: "clip-screenshot", cached: nil) { _ in nil }
        .padding()
}
