import Foundation

enum ProjectDependencyFixture {
    static let resolvedVersion1 = """
    {
      "object": {
        "pins": [
          {
            "package": "SampleNetworking",
            "repositoryURL": "https://github.com/example/sample-networking.git",
            "state": { "branch": null, "revision": "1111111111111111111111111111111111111111", "version": "5.4.2" }
          },
          {
            "package": "SampleDesign",
            "repositoryURL": "git@github.com:example/sample-design.git",
            "state": { "branch": "main", "revision": "2222222222222222222222222222222222222222", "version": null }
          }
        ]
      },
      "version": 1
    }
    """

    static let resolvedVersion2 = """
    {
      "pins" : [
        {
          "identity" : "sample-logging",
          "kind" : "remoteSourceControl",
          "location" : "https://github.com/example/sample-logging",
          "state" : { "revision" : "3333333333333333333333333333333333333333", "version" : "1.6.1" }
        },
        {
          "identity" : "sample-pinned",
          "kind" : "remoteSourceControl",
          "location" : "https://github.com/example/sample-pinned.git",
          "state" : { "revision" : "4444444444444444444444444444444444444444" }
        }
      ],
      "version" : 2
    }
    """

    static let resolvedVersion3 = """
    {
      "originHash" : "5555",
      "pins" : [
        {
          "identity" : "example.sample-charts",
          "kind" : "registry",
          "location" : "",
          "state" : { "version" : "2.0.0" }
        },
        {
          "identity" : "sharedkit",
          "kind" : "localSourceControl",
          "location" : "/Users/alex/Projects/SharedKit",
          "state" : { "revision" : "6666666666666666666666666666666666666666", "branch" : "develop" }
        }
      ],
      "version" : 3
    }
    """

    static let projectFile = """
    // !$*UTF8*$!
    {
        archiveVersion = 1;
        classes = {
        };
        objectVersion = 77;
        objects = {
            A1 /* XCRemoteSwiftPackageReference "sample-networking" */ = {
                isa = XCRemoteSwiftPackageReference;
                repositoryURL = "https://github.com/example/sample-networking.git";
                requirement = {
                    kind = upToNextMajorVersion;
                    minimumVersion = 5.0.0;
                };
            };
            A2 /* XCRemoteSwiftPackageReference "sample-exact" */ = {
                isa = XCRemoteSwiftPackageReference;
                repositoryURL = "https://github.com/example/sample-exact";
                requirement = {
                    kind = exactVersion;
                    version = 1.2.3;
                };
            };
            A3 /* XCRemoteSwiftPackageReference "sample-range" */ = {
                isa = XCRemoteSwiftPackageReference;
                repositoryURL = "https://github.com/example/sample-range";
                requirement = {
                    kind = versionRange;
                    maximumVersion = 3.0.0;
                    minimumVersion = 2.1.0;
                };
            };
            A4 /* XCRemoteSwiftPackageReference "sample-branch" */ = {
                isa = XCRemoteSwiftPackageReference;
                repositoryURL = "https://github.com/example/sample-branch";
                requirement = {
                    branch = main;
                    kind = branch;
                };
            };
            A5 /* XCRemoteSwiftPackageReference "sample-revision" */ = {
                isa = XCRemoteSwiftPackageReference;
                repositoryURL = "https://github.com/example/sample-revision";
                requirement = {
                    kind = revision;
                    revision = abc1234;
                };
            };
            A6 /* XCRemoteSwiftPackageReference "sample-minor" */ = {
                isa = XCRemoteSwiftPackageReference;
                repositoryURL = "https://github.com/example/sample-minor";
                requirement = {
                    kind = upToNextMinorVersion;
                    minimumVersion = 0.4.0;
                };
            };
            B1 /* XCLocalSwiftPackageReference "../SharedKit" */ = {
                isa = XCLocalSwiftPackageReference;
                relativePath = ../SharedKit;
            };
            C1 /* App */ = {
                isa = PBXNativeTarget;
                name = App;
            };
        };
        rootObject = C1;
    }
    """

    static let manifest = """
    // swift-tools-version: 6.0
    import PackageDescription

    let package = Package(
        name: "ExamplePackage",
        dependencies: [
            .package(url: "https://github.com/example/sample-from.git", from: "1.0.0"),
            .package(url: "https://github.com/example/sample-exact.git", exact: "2.0.0"),
            .package(url: "https://github.com/example/sample-range.git", "1.2.0"..<"2.0.0"),
            .package(url: "https://github.com/example/sample-branch.git", branch: "main"),
            .package(url: "https://github.com/example/sample-revision.git", revision: "abc1234"),
            .package(url: "https://github.com/example/sample-minor.git", .upToNextMinor(from: "0.4.0")),
            .package(name: "SharedKit", path: "../SharedKit"),
            .package(id: "example.sample-charts", from: "2.0.0"),
            // .package(url: "https://github.com/example/sample-commented.git", from: "1.0.0"),
            /* .package(url: "https://github.com/example/sample-block.git", from: "1.0.0"), */
        ],
        targets: [
            .target(name: "ExamplePackage", dependencies: [.product(name: "SampleFrom", package: "sample-from")]),
        ]
    )
    """

    static let manifestInCode = """
    // swift-tools-version: 6.0
    import PackageDescription

    var dependencies: [Package.Dependency] = [
        .package(url: "https://github.com/example/sample-from.git", from: "1.0.0"),
    ]
    if ProcessInfo.processInfo.environment["CI"] != nil {
        dependencies.append(.package(url: "https://github.com/example/sample-ci.git", from: "1.0.0"))
    }

    let package = Package(name: "ExamplePackage", dependencies: dependencies, targets: [])
    """

    static let podfileLock = """
    PODS:
      - SampleAnalytics (10.20.0):
        - SampleAnalytics/Core (= 10.20.0)
      - SampleAnalytics/Core (10.20.0):
        - SampleUtilities (~> 7.11)
      - SampleUtilities (7.10.0)
      - "SampleQuoted (1.0.0-beta.1)"
      - SampleBranch (0.3.0)
      - SampleLocal (0.1.0)
      - SampleTagged (2.3.1)
      - SamplePrivate (4.0.0)

    DEPENDENCIES:
      - SampleAnalytics (~> 10.20)
      - SampleBranch (from `https://github.com/example/sample-branch.git`, branch `main`)
      - SampleLocal (from `../SampleLocal`)
      - SampleTagged (from `https://github.com/example/sample-tagged.git`, tag `2.3.1`)
      - SamplePrivate
      - SampleQuoted (= 1.0.0-beta.1)

    SPEC REPOS:
      trunk:
        - SampleAnalytics
        - SampleUtilities
        - SampleQuoted
      https://github.com/example/specs.git:
        - SamplePrivate

    EXTERNAL SOURCES:
      SampleBranch:
        :branch: main
        :git: https://github.com/example/sample-branch.git
      SampleLocal:
        :path: "../SampleLocal"
      SampleTagged:
        :git: https://github.com/example/sample-tagged.git
        :tag: 2.3.1

    CHECKOUT OPTIONS:
      SampleBranch:
        :commit: 7777777
        :git: https://github.com/example/sample-branch.git
      SampleTagged:
        :git: https://github.com/example/sample-tagged.git
        :tag: 2.3.1

    SPEC CHECKSUMS:
      SampleAnalytics: 1a2b3c

    PODFILE CHECKSUM: 9f8e7d

    COCOAPODS: 1.15.2
    """

    static let podfile = """
    platform :ios, '16.0'
    use_frameworks!

    pod 'SampleShared'

    target 'App' do
      pod 'SampleAnalytics', '~> 10.20' # analytics
      pod "SampleLocal", :path => '../SampleLocal'

      target 'AppTests' do
        inherit! :search_paths
        pod 'SampleTestKit'
      end
    end

    abstract_target 'Widgets' do
      pod 'SampleUtilities'
    end

    post_install do |installer|
      installer.pods_project.targets.each do |target|
        if target.name == 'SampleUtilities'
          puts 'pod "NotAPod"'
        end
      end
    end
    """
}
