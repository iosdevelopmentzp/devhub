import Foundation
import DevHubDomain

@MainActor
final class CIProjectResolver {
    private let config: ConfigStore
    private let worktrees: any WorktreeLookup
    private let remote: any CodeHostLookup
    private let tools: any ToolLocating
    private var fallbackSlug: String?
    private var subscription: SubscriptionToken?

    init(config: ConfigStore, worktrees: any WorktreeLookup, remote: any CodeHostLookup, tools: any ToolLocating, events: AppEvents) {
        self.config = config
        self.worktrees = worktrees
        self.remote = remote
        self.tools = tools
        subscription = events.subscribe { [weak self] event in
            guard let self else { return }
            switch event {
            case .projectChanged, .configChanged:
                fallbackSlug = nil
            default:
                break
            }
        }
    }

    var checkoutPath: String {
        worktrees.mainCheckoutPath
    }

    var provider: CIProvider? {
        let hasConfigFile = tools.fileExists(atPath: CIPolicy.circleCIConfigPath(checkoutPath: worktrees.mainCheckoutPath))
        return CIPolicy.provider(config: config.ciConfig, hasCircleCIConfig: hasConfigFile)
    }

    func hasProvider(for jobs: [PipelineJob]) -> Bool {
        guard jobs.contains(where: { $0.ciWorkflowID != nil }) else { return false }
        return provider != nil
    }

    var allowsDiagnosticRetry: Bool {
        config.ciConfig?.diagnosticRetry == true
    }

    func project(for jobs: [PipelineJob], workflowSlug: String? = nil) -> CIProject {
        let linkSlug = jobs.lazy.compactMap { CIWorkflowLink.parse($0.webURL?.absoluteString)?.slug }.first
        let remoteSlug = remote.current.flatMap { $0.kind == .github ? "gh/\($0.path)" : nil }
        fallbackSlug = linkSlug ?? fallbackSlug ?? remoteSlug
        let slug = configuredSlug ?? workflowSlug ?? fallbackSlug
        return CIProject(checkoutPath: worktrees.mainCheckoutPath, slug: slug)
    }

    var configuredSlug: String? {
        config.ciConfig?.project.flatMap { $0.isEmpty ? nil : $0 }
    }
}
