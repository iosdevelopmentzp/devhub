import Foundation
import DevHubDomain

extension MockData {
    static let benchDiffs = ProcessInfo.processInfo.environment["DEVHUB_BENCH_PR"].flatMap(benchDiffs(spec:))

    static func benchDiffs(spec: String) -> [PullRequestFileDiff]? {
        let parts = spec.split(separator: "x").compactMap { Int($0) }
        guard parts.count == 2, parts[0] > 0, parts[1] > 0 else { return nil }
        return (0..<parts[0]).map { benchFile(index: $0, lineCount: parts[1]) }
    }

    private static let benchBodies = [
        "    let value = try await repository.load(id: request.id, includeArchived: false)",
        "    guard let session = sessions.first(where: { $0.isActive }) else { return nil }",
        "    // Keeps the previous state until the new one is ready",
        "    func update(_ model: PaymentModel, animated: Bool = true) {",
        "        presenter.show(title: \"Paid call\", message: \"The call costs 20 coins per minute\")",
        "    }",
        "",
        "    private var isEnabled: Bool { state == .ready && balance >= 20 }",
        "    let longLine = formatter.string(from: NSNumber(value: balance)) ?? \"0\" + \" coins left, next payment in \" + String(describing: nextPayment) + \" for the account \" + account.name",
        "    @Published var items: [GiftItem] = []",
        "    return items.filter { $0.price <= limit }.sorted { $0.price < $1.price }.map(GiftRowModel.init)",
        "    switch result { case .success(let value): handle(value) case .failure(let error): log(error) }",
    ]

    private static func benchFile(index: Int, lineCount: Int) -> PullRequestFileDiff {
        var lines: [String] = []
        var additions = 0
        var deletions = 0
        var row = 0
        while lines.count < lineCount {
            if row % 40 == 0 {
                lines.append("@@ -\(row + 10),40 +\(row + 10),44 @@ final class Feature\(index)ViewModel {")
            }
            let body = benchBodies[(row + index) % benchBodies.count]
            switch (row + index * 3) % 9 {
            case 2, 5:
                lines.append("+" + body)
                additions += 1
            case 4:
                lines.append("-" + body)
                deletions += 1
            default:
                lines.append(" " + body)
            }
            row += 1
        }
        let path = "ExampleUI/Feature\(index / 6)/Feature\(index)ViewModel.swift"
        return PullRequestFileDiff(
            oldPath: path,
            path: path,
            kind: .modified,
            additions: additions,
            deletions: deletions,
            diff: GitDiff(lines: lines, droppedLines: 0, isBinary: false),
            isTooLarge: false
        )
    }
}
