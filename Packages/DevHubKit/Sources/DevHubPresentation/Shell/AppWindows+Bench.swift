#if DEBUG
import AppKit

package extension AppWindows {
    func debugScrollBench(iid: Int, to path: String, assembly: PresentationAssembly) async {
        let environment = ProcessInfo.processInfo.environment
        let settle = Double(environment["DEVHUB_BENCH_SETTLE"] ?? "") ?? 5
        for _ in 0..<600 where visiblePullRequestContentView == nil || assembly.pullRequestDetails.isLoaded(iid) == false {
            try? await Task.sleep(for: .milliseconds(100))
        }
        try? await Task.sleep(for: .seconds(settle))
        guard let root = visiblePullRequestContentView, let scrollView = BenchProbe.tallestScrollView(in: root) else {
            Self.finishBench(["error": "no scroll view"], to: path)
            return
        }
        let meter = RunLoopMeter()
        var report: [String: Any] = [
            "spec": environment["DEVHUB_BENCH_PR"] ?? "sample",
            "documentHeightStart": Double(scrollView.documentView?.frame.height ?? 0),
            "viewportHeight": Double(scrollView.contentView.bounds.height),
            "viewCountStart": BenchProbe.viewCount(in: root),
            "viewClassesStart": BenchProbe.viewClasses(in: root, limit: 20),
            "memoryStartMB": BenchProbe.memoryMegabytes(),
        ]

        if environment["DEVHUB_BENCH_QUICK"] != "1" {
            RenderBench.reset()
            report["slow40pt"] = await Self.scrollSlowly(scrollView, meter: meter)
            report["fast450pt"] = await Self.scrollFast(scrollView, meter: meter)
            report["mapper.scrolling"] = Self.mapperReport()
            report["documentHeightEnd"] = Double(scrollView.documentView?.frame.height ?? 0)
        }

        guard environment["DEVHUB_BENCH_SCROLL_ONLY"] != "1" else {
            Self.finishBench(report, to: path)
            return
        }
        BenchProbe.scroll(scrollView, to: 0)
        try? await Task.sleep(for: .seconds(1))
        RenderBench.reset()
        let comment = await Self.type("abcdefghijklmnopqrst", intoFieldStartingWith: "Comment on", in: root, meter: meter)
        report["commentKeystroke"] = BenchSummary.summary(ofSeconds: comment.map(\.busy))?.json
        report["commentKeystrokeLongestStep"] = BenchSummary.summary(ofSeconds: comment.map(\.longest))?.json
        report["mapper.commentTyping"] = Self.mapperReport()

        RenderBench.reset()
        let filter = await Self.type("feature", intoFieldStartingWith: "Filter files", in: root, meter: meter)
        report["filterKeystroke"] = BenchSummary.summary(ofSeconds: filter.map(\.busy))?.json
        report["filterKeystrokeLongestStep"] = BenchSummary.summary(ofSeconds: filter.map(\.longest))?.json
        report["mapper.filterTyping"] = Self.mapperReport()

        RenderBench.reset()
        var toggles: [RunLoopMeter.Sample] = []
        for _ in 0..<10 {
            toggles.append(await meter.sample(waiting: .milliseconds(400)) { assembly.pullRequestDetails.toggleCIHistory(of: iid) })
        }
        report["sectionToggle"] = BenchSummary.summary(ofSeconds: toggles.map(\.busy))?.json
        report["sectionToggleLongestStep"] = BenchSummary.summary(ofSeconds: toggles.map(\.longest))?.json
        report["mapper.sectionToggle"] = Self.mapperReport()

        report["viewCountEnd"] = BenchProbe.viewCount(in: root)
        report["memoryEndMB"] = BenchProbe.memoryMegabytes()
        Self.finishBench(report, to: path)
    }

    private static func scrollSlowly(_ scrollView: NSScrollView, meter: RunLoopMeter) async -> [String: Any]? {
        var steps: [Double] = []
        var y: CGFloat = 0
        for _ in 0..<250 {
            y += 40
            let target = y
            steps.append(await meter.measure(waiting: .milliseconds(34)) { BenchProbe.scroll(scrollView, to: target) })
        }
        return BenchSummary.summary(ofSeconds: steps)?.json
    }

    private static func scrollFast(_ scrollView: NSScrollView, meter: RunLoopMeter) async -> [String: Any]? {
        var steps: [Double] = []
        var y = scrollView.contentView.bounds.origin.y
        var direction: CGFloat = 1
        for _ in 0..<200 {
            let limit = max((scrollView.documentView?.frame.height ?? 0) - scrollView.contentView.bounds.height, 0)
            y += direction * 450
            if y >= limit {
                y = limit
                direction = -1
            } else if y <= 0 {
                y = 0
                direction = 1
            }
            let target = y
            steps.append(await meter.measure(waiting: .milliseconds(50)) { BenchProbe.scroll(scrollView, to: target) })
        }
        return BenchSummary.summary(ofSeconds: steps)?.json
    }

    private static func type(_ text: String, intoFieldStartingWith prefix: String, in root: NSView, meter: RunLoopMeter) async -> [RunLoopMeter.Sample] {
        guard let field = BenchProbe.textField(in: root, placeholderPrefix: prefix), let window = field.window, window.makeFirstResponder(field), let editor = field.currentEditor() as? NSTextView else {
            return []
        }
        try? await Task.sleep(for: .milliseconds(500))
        var keys: [RunLoopMeter.Sample] = []
        for letter in text {
            keys.append(await meter.sample(waiting: .milliseconds(400)) { editor.insertText(String(letter), replacementRange: editor.selectedRange()) })
        }
        return keys
    }

    private static func mapperReport() -> [String: Any] {
        [
            "calls": RenderBench.mapperCalls,
            "msPerCall": RenderBench.mapperCalls > 0 ? (RenderBench.mapperSeconds / Double(RenderBench.mapperCalls) * 100_000).rounded() / 100 : 0,
        ]
    }

    private static func finishBench(_ report: [String: Any], to path: String) {
        if let data = try? JSONSerialization.data(withJSONObject: report, options: [.prettyPrinted, .sortedKeys]) {
            try? data.write(to: URL(fileURLWithPath: path))
        }
        NSApp.terminate(nil)
    }
}
#endif
