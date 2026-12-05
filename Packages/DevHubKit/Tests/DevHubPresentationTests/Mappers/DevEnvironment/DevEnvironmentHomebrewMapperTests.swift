import Testing
import DevHubDomain
import DevHubMocks
@testable import DevHubPresentation

@MainActor
@Suite struct DevEnvironmentHomebrewMapperTests {
    @Test func theModelSplitsThePackagesAndCountsThem() {
        let model = DevEnvironmentHomebrewMapper.model(MockData.devEnvironmentHomebrew, outdated: nil)

        #expect(model.summary == "Homebrew 4.6.3 in /opt/homebrew")
        #expect(model.count == "9")
        #expect(model.onRequest.count == 5)
        #expect(model.dependencies.count == 3)
        #expect(model.casks.map(\.name) == ["font-jetbrains-mono"])
        #expect(model.outdated == nil)
        #expect(model.outdatedText == nil)
    }

    @Test func newerVersionsGiveACommandToCopy() {
        let model = DevEnvironmentHomebrewMapper.model(MockData.devEnvironmentHomebrew, outdated: MockData.devEnvironmentOutdated)

        #expect(model.outdated?.map(\.version) == ["2.80.0 → 2.81.0", "24.8.0 → 24.9.0"])
        #expect(model.outdated?.map(\.upgradeCommand) == ["brew upgrade gh", "brew upgrade node"])
        #expect(model.outdatedText?.hasPrefix("2 packages have a newer version") == true)
    }

    @Test func noNewerVersionSaysEverythingIsUpToDate() {
        let model = DevEnvironmentHomebrewMapper.model(MockData.devEnvironmentHomebrew, outdated: [])

        #expect(model.outdatedText == "Every package is up to date.")
        #expect(model.outdated == [])
    }

    @Test func aCaskIsUpgradedAsACask() {
        let row = DevEnvironmentHomebrewMapper.outdatedRow(DevEnvironmentOutdatedPackage(name: "font-jetbrains-mono", installed: "2.3", latest: "2.4", isCask: true))

        #expect(row.upgradeCommand == "brew upgrade --cask font-jetbrains-mono")
        #expect(row.summary == "App (cask)")
        #expect(DevEnvironmentHomebrewModel.preview.outdated?.count == 1)
    }
}
