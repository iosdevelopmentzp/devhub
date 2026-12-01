import Foundation

package struct RunLastBuildUseCase: Sendable {
    package let build: any BuildRepository
    package let simulators: any SimulatorRepository
    package let install: AppInstallStep

    package init(build: any BuildRepository, simulators: any SimulatorRepository, install: AppInstallStep) {
        self.build = build
        self.simulators = simulators
        self.install = install
    }

    package func run(_ request: BuildRequest) -> AsyncThrowingStream<BuildEvent, Error> {
        AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    try await pipeline(request, continuation: continuation)
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    private func pipeline(_ request: BuildRequest, continuation: AsyncThrowingStream<BuildEvent, Error>.Continuation) async throws {
        continuation.yield(.step("Locating the last build", progress: nil))
        guard let lastBuild = build.lastBuild(
            projectPath: request.projectPath,
            container: request.container,
            scheme: request.scheme,
            configuration: request.configuration,
            isPhysicalDevice: request.isPhysicalDevice
        ) else {
            throw BuildError.noLastBuild(scheme: request.scheme, configuration: request.configuration)
        }
        continuation.yield(.output("App: \(lastBuild.product.appPath)"))

        if request.isPhysicalDevice == false {
            continuation.yield(.step("Booting \(request.simulatorName)", progress: nil))
            try await simulators.boot(udid: request.simulatorUDID)
            try Task.checkCancellation()
        }

        try await install.run(lastBuild.product, request: request, continuation: continuation)
    }
}
