import AppKit
import Foundation
import DevHubDomain

final class ClipboardPoller: @unchecked Sendable {
    private let queue = DispatchQueue(label: "devhub.clipboard.poller", qos: .utility)
    private let pasteboardName: NSPasteboard.Name
    private let interval: TimeInterval
    private let ignoring: Set<String>
    private let textLimit: Int
    private let frontApp: @Sendable () -> ClipboardSourceApp?
    private let marks: ClipboardWriteMarks
    private let continuation: AsyncStream<ClipboardCapture>.Continuation

    private var timer: (any DispatchSourceTimer)?
    private var lastCount: Int?

    init(
        pasteboardName: NSPasteboard.Name,
        interval: TimeInterval,
        ignoring: Set<String>,
        textLimit: Int,
        frontApp: @escaping @Sendable () -> ClipboardSourceApp?,
        marks: ClipboardWriteMarks,
        continuation: AsyncStream<ClipboardCapture>.Continuation
    ) {
        self.pasteboardName = pasteboardName
        self.interval = interval
        self.ignoring = ignoring
        self.textLimit = textLimit
        self.frontApp = frontApp
        self.marks = marks
        self.continuation = continuation
    }

    func start() {
        queue.sync { [self] in
            lastCount = NSPasteboard(name: pasteboardName).changeCount
            resume()
        }
    }

    func setActive(_ isActive: Bool) {
        queue.async { [self] in
            guard isActive else {
                suspend()
                return
            }
            guard timer == nil, lastCount != nil else { return }
            tick()
            resume()
        }
    }

    func stop() {
        queue.async { [self] in
            suspend()
            lastCount = nil
        }
    }

    private func resume() {
        guard timer == nil else { return }
        let timer = DispatchSource.makeTimerSource(queue: queue)
        timer.schedule(deadline: .now() + interval, repeating: interval, leeway: .milliseconds(Int(interval * 200)))
        timer.setEventHandler { [weak self] in
            guard let self else { return }
            tick()
        }
        timer.resume()
        self.timer = timer
    }

    private func suspend() {
        timer?.cancel()
        timer = nil
    }

    private func tick() {
        let pasteboard = NSPasteboard(name: pasteboardName)
        let count = pasteboard.changeCount
        guard count != lastCount, pasteboard.types?.isEmpty == false else { return }
        lastCount = count
        guard marks.take(count) == false else { return }
        let capture = ClipboardPasteboardReader.capture(from: pasteboard, sourceApp: frontApp(), ignoring: ignoring, textLimit: textLimit, now: Date())
        continuation.yield(capture)
    }
}
