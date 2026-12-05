# ADR 034. Dependencies tool in Utils

Date: 2026-12-05. Status: accepted, build step and late step on the branch `feat/utils-dependencies`. Brief F10 of `docs/feature-plan.md`.

## Context

The owner asked for a view of the packages of the current project (2026-12-05): which Swift packages and pods it uses, in which versions, which of them the project asks for itself and which come through another package, where each comes from, and what is wrong. Today this means reading `Package.resolved`, `project.pbxproj` and `Podfile.lock` by hand.

## Decisions

### D1. Read files only

The first version reads files of the active checkout and runs no tool (owner decision 4 of 2026-12-05). No `swift package`, no `pod`, no `git ls-remote`. So the tool needs no consent, no new executable and no network.

| File | Where | Gives |
|---|---|---|
| `Package.resolved`, formats 1, 2 and 3 | the top folder, `<name>.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/`, `<name>.xcworkspace/xcshareddata/swiftpm/` | every resolved Swift package: identity, address, version, branch, revision |
| `project.pbxproj` | every `<name>.xcodeproj` | the packages the Xcode project asks for (`XCRemoteSwiftPackageReference`, `XCLocalSwiftPackageReference`) and their rule |
| `Package.swift` | the top folder and the folder of the Xcode container of the config | the packages a package project asks for, by a text scan |
| `Package.swift` of each checkout | `SourcePackages/checkouts/` in the DerivedData folder of the project, `.build/checkouts/`, the folder of a local package | which package needs which |
| `Podfile.lock` | the first folder that has one | the pods, their versions and their own dependencies, the direct pods with their rule, the sources, the CocoaPods version |
| `Pods/Manifest.lock` | next to `Podfile.lock` | whether the installed pods match the lock file |
| `Podfile` | next to `Podfile.lock` | the targets and the pods each target names, by a text scan |

The search looks at the top folder of the checkout, at the folder of `xcode.container` from the config, and one level down (for a project in `ios/`). It skips hidden folders, `Pods`, `build`, `DerivedData`, `node_modules`, `Carthage`, `vendor` and `fastlane`. A `Package.swift` one level down is not read as the project manifest: there it is usually a local package.

`project.pbxproj` is the old text property list, which `PropertyListSerialization` reads. `Podfile.lock` has one fixed YAML shape; a small line reader reads it, no YAML library. `Pods/Manifest.lock` is a copy of `Podfile.lock` that `pod install` writes; CocoaPods compares the two files, so the tool does the same.

### D2. What a text scan cannot know

`Package.swift` is Swift code and `Podfile` is Ruby code. The tool does not run them.

- `Package.swift`: the scan finds each `.package(…)` call outside comments and reads `url:`, `path:`, `id:`, `from:`, `exact:`, `branch:`, `revision:`, `.upToNextMajor(from:)`, `.upToNextMinor(from:)`, `.exact(…)`, `.branch(…)`, `.revision(…)` and a `"1.0.0"..<"2.0.0"` range. A manifest is "not understood" when a call has no address in quotes, or when the list is built in code (`dependencies.append`, `dependencies +=`, `dependencies: someList`). Then every package that the manifest does not name directly is "direct or transitive: not known".
- `Podfile`: the scan follows `target`, `abstract_target`, `do` blocks and `end`, and lists the `pod` lines per target. A `pod` line outside a target belongs to every target (shown without a name). This part is a best effort and only names the files and targets of a pod.

### D3. Direct, transitive, not known

`ProjectDependencyGraphPolicy` merges the files into one graph per manager.

- Swift packages: a package that the Xcode project or the package manifest asks for is direct. The others are transitive when every manifest was understood, else not known. Without any of these files, but with the checkouts on disk, the packages that no other package needs are direct.
- The "needs" links of Swift packages are known only when a checkout manifest was read for every resolved package that is not from a registry. Without them the screen shows the packages of the manager as a flat list in two groups, Direct and Transitive (or Not known).
- Pods: `DEPENDENCIES` gives the direct pods; `PODS` gives the links, which are always known. A subspec (`Name/Core`) is a pod of its own, and its source is the source of its root pod.
- The paths from the project to a package ("used by") walk the "needs" links up to a direct package: at most 20 paths, the shortest first.

### D4. Findings

`ProjectDependencyFindingPolicy`, in this order:

1. `Pods/Manifest.lock` differs from `Podfile.lock`, or is missing: "Run `pod install`". The build fails with "The sandbox is not in sync with the Podfile.lock".
2. The project asks for remote packages but has no `Package.resolved`.
3. A local path that does not exist (a local Swift package or a pod with `:path`).
4. The version of a pod does not fit the rule of another pod that needs it (`~>`, `>=`, `>`, `<`, `<=`, `=`, `!=`, several rules with commas, by `SemanticVersion`).
5. One package in two versions in two `Package.resolved` files of the checkout.
6. One repository under two addresses (ssh and https, with and without `.git`).
7. The same library through Swift packages and through CocoaPods (the root name of the pod equals the identity or the name of the package).
8. A package that follows a branch: the code can change with each resolve. A package fixed to a bare revision: it gets no version updates.

### D5. The screen

Utils → Dependencies. `ScreenToolbar`: the counts ("14 packages · 6 direct"), `SegmentedTabs(.track)` Tree / List, the manager (All, Swift packages, CocoaPods), the filter and Refresh. A "Problems" card on top. Tree: the direct packages on the top level; a row opens to the packages it needs; a package under several parents has the mark "also under 3". With a filter the tree keeps the rows on the way to a match and opens them. List: every package once, by name, with its "used by" path. A selected row shows a details card: the rule, the resolved version, the revision, the files that name it and the paths from the project. Hover actions and the context menu: Copy Name and Version, Copy Address, Open Repository, Show in Finder.

### D6. Off the main thread

The file search, every read and every parse run in `FileProjectDependencyRepository.snapshot` (`@concurrent`). The graph, the findings and the paths are built in a `@concurrent` function of the store. The store keeps the row models and builds them again only when the data, the filter, the mode, the manager or an opened row changes; a `body` builds no model and the list is lazy. The tool reads when it shows, on Refresh, and after a change of the project, the active checkout or the branch while it is on screen. No timer and no file watch.

## Put off

Each point needs an answer of the owner first (open question 4 of `docs/feature-plan.md`).

- "What is outdated": `git ls-remote --tags <address>` by a button, and `pod outdated`. The first contacts the hosts of other people's repositories, which DevHub does not do today; the second updates the spec data from the network and takes long. `ProjectDependency.newestVersion` is in the model from the start, so the later step is small.
- The exact tree from `swift package show-dependencies --format json`: it works only in a package folder and resolves the packages first (network, writes to `.build`).
- A drawn graph with boxes and lines. The tree and the "used by" paths answer the same questions and stay readable with 60 packages.

## Step log

| Commit | What it did |
|---|---|
| `6843c45` | F10: the Dependencies tool in Utils: the tree and the list of Swift packages and CocoaPods, the Problems card, the details card; files only, off the main actor. |
