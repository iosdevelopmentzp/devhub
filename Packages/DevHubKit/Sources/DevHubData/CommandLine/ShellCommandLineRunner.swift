import Foundation
import DevHubDomain

struct ShellCommandLineRunner: CommandLineRunning {
    let shell: ShellRunner
    let chunkInterval: Duration

    func run(_ request: CommandLineRequest) -> AsyncThrowingStream<CommandLineEvent, any Error> {
        let shell = shell
        let interval = chunkInterval
        return AsyncThrowingStream { continuation in
            let chunker = OutputChunker(interval: interval) { continuation.yield(.output($0)) }
            let task = Task {
                do {
                    let status = try await shell.stream(
                        "zsh",
                        Self.arguments(request),
                        cwd: request.folder,
                        environment: request.environment,
                        stop: .terminateGroup,
                        redactsOutput: true
                    ) { line in
                        chunker.add(line)
                    }
                    chunker.flush()
                    continuation.yield(.exited(status))
                    continuation.finish()
                } catch {
                    chunker.flush()
                    continuation.finish(throwing: error)
                }
            }
            continuation.onTermination = { _ in
                task.cancel()
            }
        }
    }

    static func arguments(_ request: CommandLineRequest) -> [String] {
        ["-c", request.command]
    }
}
