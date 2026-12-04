import Foundation

package protocol CommandLineRunning: Sendable {
    func run(_ request: CommandLineRequest) -> AsyncThrowingStream<CommandLineEvent, any Error>
}
