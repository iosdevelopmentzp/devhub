import AppKit
import SwiftUI

package struct ReadOnlyTextView: NSViewRepresentable {
    package var text: String
    package var fontSize: CGFloat

    package init(text: String, fontSize: CGFloat = 11) {
        self.text = text
        self.fontSize = fontSize
    }

    package func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    package func makeNSView(context: Context) -> NSScrollView {
        let scrollView = NSTextView.scrollableTextView()
        scrollView.drawsBackground = false
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = false
        guard let textView = scrollView.documentView as? NSTextView else { return scrollView }
        textView.isEditable = false
        textView.isSelectable = true
        textView.isRichText = false
        textView.drawsBackground = false
        textView.textContainerInset = NSSize(width: 10, height: 6)
        textView.font = .monospacedSystemFont(ofSize: fontSize, weight: .regular)
        textView.textColor = .labelColor
        textView.isAutomaticLinkDetectionEnabled = false
        textView.isAutomaticDataDetectionEnabled = false
        textView.layoutManager?.allowsNonContiguousLayout = true
        show(text, in: textView, coordinator: context.coordinator)
        return scrollView
    }

    package func updateNSView(_ scrollView: NSScrollView, context: Context) {
        guard let textView = scrollView.documentView as? NSTextView, context.coordinator.shown != text else { return }
        let followsEnd = Self.isAtEnd(scrollView)
        show(text, in: textView, coordinator: context.coordinator)
        guard followsEnd else { return }
        DispatchQueue.main.async {
            Self.scrollToEnd(textView)
        }
    }

    private func show(_ text: String, in textView: NSTextView, coordinator: Coordinator) {
        let shown = coordinator.shown as NSString
        if shown.length > 0, text.hasPrefix(coordinator.shown), let storage = textView.textStorage {
            let added = (text as NSString).substring(from: shown.length)
            storage.append(NSAttributedString(string: added, attributes: attributes))
        } else {
            textView.textStorage?.setAttributedString(NSAttributedString(string: text, attributes: attributes))
        }
        coordinator.shown = text
    }

    private var attributes: [NSAttributedString.Key: Any] {
        [.font: NSFont.monospacedSystemFont(ofSize: fontSize, weight: .regular), .foregroundColor: NSColor.labelColor]
    }

    private static func scrollToEnd(_ textView: NSTextView) {
        textView.scrollRangeToVisible(NSRange(location: textView.textStorage?.length ?? 0, length: 0))
    }

    private static func isAtEnd(_ scrollView: NSScrollView) -> Bool {
        guard let documentView = scrollView.documentView else { return true }
        let visible = scrollView.contentView.documentVisibleRect
        return visible.maxY >= documentView.bounds.maxY - 24
    }

    package final class Coordinator {
        var shown = ""
    }
}

#Preview {
    ReadOnlyTextView(text: "a1b2c3d Add the login screen\nd4e5f6a Update the build settings")
        .frame(width: 320, height: 120)
        .padding()
}
