#if DEBUG
import AppKit

enum BenchProbe {
    static func tallestScrollView(in root: NSView) -> NSScrollView? {
        views(in: root)
            .compactMap { $0 as? NSScrollView }
            .max { ($0.documentView?.frame.height ?? 0) < ($1.documentView?.frame.height ?? 0) }
    }

    static func textField(in root: NSView, placeholderPrefix: String) -> NSTextField? {
        views(in: root)
            .compactMap { $0 as? NSTextField }
            .first { placeholder(of: $0).hasPrefix(placeholderPrefix) }
    }

    static func viewCount(in root: NSView) -> Int {
        views(in: root).count
    }

    static func viewClasses(in root: NSView, limit: Int) -> [String: Int] {
        let counts = Dictionary(grouping: views(in: root)) { String(describing: type(of: $0)) }.mapValues(\.count)
        return Dictionary(uniqueKeysWithValues: counts.sorted { $0.value > $1.value }.prefix(limit).map { ($0.key, $0.value) })
    }

    static func scroll(_ scrollView: NSScrollView, to y: CGFloat) {
        let clipView = scrollView.contentView
        clipView.scroll(to: NSPoint(x: clipView.bounds.origin.x, y: y))
        scrollView.reflectScrolledClipView(clipView)
    }

    static func memoryMegabytes() -> Double {
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<integer_t>.size)
        let result = withUnsafeMutablePointer(to: &info) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count) }
        }
        guard result == KERN_SUCCESS else { return 0 }
        return (Double(info.phys_footprint) / 1_048_576).rounded()
    }

    private static func placeholder(of field: NSTextField) -> String {
        field.placeholderString ?? field.placeholderAttributedString?.string ?? ""
    }

    private static func views(in root: NSView) -> [NSView] {
        var found: [NSView] = []
        var stack = [root]
        while let view = stack.popLast() {
            found.append(view)
            stack.append(contentsOf: view.subviews)
        }
        return found
    }
}
#endif
