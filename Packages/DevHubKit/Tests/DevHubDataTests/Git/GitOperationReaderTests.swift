import DevHubDomain
import DevHubTestSupport
import Foundation
import Testing
@testable import DevHubData

@Suite struct GitOperationReaderTests {
    private let directory: TemporaryDirectory

    init() throws {
        directory = try TemporaryDirectory()
    }

    private var checkout: String {
        directory.path("checkout")
    }

    private func mainCheckout(markers: [String]) throws {
        _ = try directory.write("ref: refs/heads/main\n", to: "checkout/.git/HEAD")
        for marker in markers {
            _ = try directory.write("", to: "checkout/.git/\(marker)")
        }
    }

    @Test(arguments: [
        ("rebase-merge/head-name", GitOperation.rebase),
        ("rebase-apply/next", GitOperation.rebase),
        ("MERGE_HEAD", GitOperation.merge),
        ("CHERRY_PICK_HEAD", GitOperation.cherryPick),
    ])
    func aMarkerInTheGitFolderNamesTheOperation(marker: String, operation: GitOperation) throws {
        try mainCheckout(markers: [marker])

        #expect(GitOperationReader.operation(inCheckout: checkout) == operation)
    }

    @Test func aCleanCheckoutHasNoOperation() throws {
        try mainCheckout(markers: [])

        #expect(GitOperationReader.gitDirectory(ofCheckout: checkout) == directory.path("checkout/.git"))
        #expect(GitOperationReader.operation(inCheckout: checkout) == nil)
    }

    @Test func aLinkedWorktreeFollowsItsGitFile() throws {
        _ = try directory.write("", to: "main/.git/worktrees/linked/MERGE_HEAD")
        _ = try directory.write("gitdir: \(directory.path("main/.git/worktrees/linked"))\n", to: "checkout/.git")

        #expect(GitOperationReader.gitDirectory(ofCheckout: checkout) == directory.path("main/.git/worktrees/linked"))
        #expect(GitOperationReader.operation(inCheckout: checkout) == .merge)
    }

    @Test func aRelativeGitFilePathStartsAtTheCheckout() throws {
        _ = try directory.write("", to: "checkout/.gitdata/CHERRY_PICK_HEAD")
        _ = try directory.write("gitdir: .gitdata\n", to: "checkout/.git")

        #expect(GitOperationReader.operation(inCheckout: checkout) == .cherryPick)
    }

    @Test func aFolderWithoutGitHasNoOperation() throws {
        _ = try directory.write("", to: "checkout/README.md")

        #expect(GitOperationReader.gitDirectory(ofCheckout: checkout) == nil)
        #expect(GitOperationReader.operation(inCheckout: checkout) == nil)
    }
}
