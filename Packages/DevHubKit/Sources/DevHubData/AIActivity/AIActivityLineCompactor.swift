import Foundation
import DevHubDomain

enum AIActivityLineCompactor {
    static let directLimit = 64 * 1024
    static let longestString = 1024

    private static let quote = UInt8(ascii: "\"")
    private static let backslash = UInt8(ascii: "\\")

    static func prepared(_ line: Data) -> Data {
        guard line.count > directLimit else { return line }
        return compact(line, longest: longestString)
    }

    static func compact(_ line: Data, longest: Int) -> Data {
        line.withUnsafeBytes { raw in
            let count = raw.count
            var output = Data()
            output.reserveCapacity(min(count, directLimit))
            var index = 0
            var copied = 0
            while index < count {
                guard raw[index] == quote else {
                    index += 1
                    continue
                }
                var end = index + 1
                while end < count, raw[end] != quote {
                    end += raw[end] == backslash ? 2 : 1
                }
                let stop = min(end + 1, count)
                if stop - index - 2 > longest {
                    output.append(contentsOf: UnsafeRawBufferPointer(rebasing: raw[copied..<index]))
                    output.append(contentsOf: [quote, quote])
                    copied = stop
                }
                index = stop
            }
            output.append(contentsOf: UnsafeRawBufferPointer(rebasing: raw[copied..<count]))
            return output
        }
    }
}
