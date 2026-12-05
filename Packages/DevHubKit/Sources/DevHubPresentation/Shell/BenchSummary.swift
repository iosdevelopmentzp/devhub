#if DEBUG
import Foundation

struct BenchSummary: Equatable {
    var steps: Int
    var meanMs: Double
    var p50Ms: Double
    var p95Ms: Double
    var maxMs: Double
    var over8ms: Int
    var over16ms: Int
    var over50ms: Int

    static func summary(ofSeconds seconds: [Double]) -> BenchSummary? {
        let sorted = seconds.map { $0 * 1_000 }.sorted()
        guard let last = sorted.last else { return nil }
        func percentile(_ fraction: Double) -> Double {
            rounded(sorted[min(sorted.count - 1, Int(Double(sorted.count) * fraction))])
        }
        return BenchSummary(
            steps: sorted.count,
            meanMs: rounded(sorted.reduce(0, +) / Double(sorted.count)),
            p50Ms: percentile(0.5),
            p95Ms: percentile(0.95),
            maxMs: rounded(last),
            over8ms: sorted.filter { $0 > 8.3 }.count,
            over16ms: sorted.filter { $0 > 16.7 }.count,
            over50ms: sorted.filter { $0 > 50 }.count
        )
    }

    var json: [String: Any] {
        ["steps": steps, "meanMs": meanMs, "p50Ms": p50Ms, "p95Ms": p95Ms, "maxMs": maxMs, "over8ms": over8ms, "over16ms": over16ms, "over50ms": over50ms]
    }

    private static func rounded(_ value: Double) -> Double {
        (value * 100).rounded() / 100
    }
}
#endif
