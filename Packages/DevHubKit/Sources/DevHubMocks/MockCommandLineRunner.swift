import Foundation
import DevHubDomain

struct MockCommandLineRunner: CommandLineRunning {
    func run(_ request: CommandLineRequest) -> AsyncThrowingStream<CommandLineEvent, any Error> {
        AsyncThrowingStream { continuation in
            continuation.yield(.output(MockData.commandLineOutput))
            continuation.yield(.exited(0))
            continuation.finish()
        }
    }
}
