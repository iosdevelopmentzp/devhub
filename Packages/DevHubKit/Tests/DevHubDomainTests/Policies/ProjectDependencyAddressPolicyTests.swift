import DevHubDomain
import Foundation
import Testing

@Suite struct ProjectDependencyAddressPolicyTests {
    @Test(arguments: [
        ("https://github.com/example/sample-networking.git", ProjectDependencyPinKind.remote, "sample-networking"),
        ("git@github.com:example/Sample-Logging.git", .remote, "sample-logging"),
        ("https://github.com/example/sample-images/", .remote, "sample-images"),
        ("../SharedKit", .local, "sharedkit"),
        ("example.sample-charts", .registry, "example.sample-charts"),
    ])
    func identityOfALocation(location: String, kind: ProjectDependencyPinKind, identity: String) {
        #expect(ProjectDependencyAddressPolicy.identity(of: location, kind: kind) == identity)
    }

    @Test(arguments: [
        "https://github.com/example/app.git",
        "https://github.com/example/app",
        "git@github.com:example/app.git",
        "ssh://git@github.com/example/app",
        "https://GitHub.com/Example/App/",
    ])
    func everyFormOfOneAddressIsTheSame(address: String) {
        #expect(ProjectDependencyAddressPolicy.normalized(address) == "github.com/example/app")
    }

    @Test func showsTheHostAndThePath() {
        #expect(ProjectDependencyAddressPolicy.displayed("git@gitlab.com:example/App.git") == "gitlab.com/example/App")
    }

    @Test func aWebLinkExistsOnlyForAHostAddress() {
        #expect(ProjectDependencyAddressPolicy.webURL(of: "git@github.com:example/app.git")?.absoluteString == "https://github.com/example/app")
        #expect(ProjectDependencyAddressPolicy.webURL(of: "../SharedKit") == nil)
        #expect(ProjectDependencyAddressPolicy.webURL(of: "/Users/alex/SharedKit") == nil)
    }
}
