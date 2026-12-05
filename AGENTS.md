# DevHub

Personal macOS menu bar panel for daily development work across many repositories: git, worktrees, pull requests, simulators, builds, logs, network mocks, AI sessions, quick actions and scripts. The core is generic. Project knowledge lives in `.devhub/` config files.

Read first, in this order: this file, `docs/STATUS.md` (where the project stands), `docs/adr/001-port-from-main-devhub.md` (the plan of the current rewrite and its step log), `docs/adr/002-config-system.md` (how the config system sits in the modules), `docs/ARCHITECTURE.md` (the module contract), `docs/extensions.md` (the config schema), `docs/customization.md` (the map from a need to a config mechanism, for a change that may need no code). Skills under `.github/skills/` explain how to do common tasks; load the matching one before the task.

## Project

- Xcode project `DevHub.xcodeproj`, one app target `DevHub`, macOS 26.4+, Swift 6 language mode. The target holds only `DevHub/DevHubApp.swift` and `Assets.xcassets` and links the product `DevHubComposition`.
- Local package `Packages/DevHubKit` (tools 6.2, Swift 6) with the modules `DevHubDomain`, `DevHubData`, `DevHubMocks`, `DevHubUI`, `DevHubPresentation`, `DevHubComposition`, `DevHubTestSupport` and four test targets. `project.pbxproj` holds the package reference.
- No App Sandbox. Ad-hoc signing ("Sign to Run Locally"). `INFOPLIST_KEY_LSUIElement = YES`: no Dock icon by default. Keep it this way: a sandbox would block `git`, `xcrun` and `xcodebuild`.
- `DevHub/` is an Xcode synchronized folder. Edit `project.pbxproj` only for build settings, never for file lists. New code goes into the package.
- No third-party packages. No new executable, GitHub Action, host or version change without the owner's consent and a risk analysis first: `.claude/rules/dependencies.md`. The inventory is `docs/DEPENDENCIES.md`; `Scripts/check-dependencies.sh` enforces `Scripts/allowed-tools.txt` and `Scripts/allowed-hosts.txt`.
- The remote `origin` is a public GitHub repository. Push `main` after each squash commit when build, tests, the anonymity check and the smoke check are green (see Git). Never force-push. Everything pushed is public, so the anonymity rules apply to every file and every commit message. A separate playground repository on the same account tests the pull request features.

## Build and test

| Command | What it does |
|---|---|
| `Scripts/build.sh [Debug\|Release]` | Runs `Scripts/check-layers.sh`, `Scripts/check-anonymous.sh` and `Scripts/check-dependencies.sh`, then `xcodebuild -quiet` into `DerivedData/`, prints the `.app` path. `SKIP_LAYER_CHECK=1` skips the layer check |
| `Scripts/test.sh [args]` | `swift test -q` on the package, one summary line, exit code forwarded. `--skip integration` skips the process suites, `--filter <Suite>` runs one suite |
| `Scripts/smoke.sh` | Starts the Debug build headless for 3 s and prints `alive` or `dead` |
| `Scripts/snapshot.sh <out folder> <name> [ENV=VALUE …]` | Starts the Debug build on the mock ports with the panel open, writes `<name>.png`, stops the app. `DEVHUB_PANEL_SIZE=640x820` for a narrow panel. Takes the keyboard focus for a second: one batch at the end of the work |
| `Scripts/run.sh` | Debug build, quits a running copy of this build, opens the new one |
| `Scripts/install.sh` | Release build into `/Applications/DevHub Generic.app`, so it runs next to the main DevHub in `/Applications/DevHub.app`. Creates the build clone in `~/Library/Application Support/DevHub Generic/source` and writes `update/installed.json` there |
| `Scripts/update.sh` | Run by the app from the build clone: fetch and reset to `origin/main`, then `install.sh` with the phases in `update/status.json` and the output in `update/update.log`. ADR 014 |
| `Scripts/check-anonymous.sh` | Fails on a name of the owner's projects (from `~/.devhub/anonymity-denylist.txt`, outside the repository), a bundle ID, plist suite or host that is not a sample value, in any file or in the last commit message |
| `Scripts/check-dependencies.sh` | Fails on a package dependency, a package manager file, a GitHub Action without a commit SHA, an executable the Swift sources start that is not in `Scripts/allowed-tools.txt`, or a host in `DevHubData` that is not in `Scripts/allowed-hosts.txt` |
| `.github/workflows/ci.yml` | GitHub Actions on a `macos-26` runner for each push of `main` and each pull request: layer check, anonymity check (built-in patterns only), dependency check, Debug build, smoke check, every test in a serial run (`--no-parallel`) |

Every change: `Scripts/build.sh` prints `layers: ok`, `anonymous: ok`, `dependencies: ok` and the app path; anything else is a failure. `Scripts/test.sh` prints one `Test run with … passed` line. A missing test for new logic counts as a failure. Before a commit that changes a view, look at the screen: `Scripts/run.sh`, or a headless snapshot (`DEVHUB_OPEN_PANEL=1 DEVHUB_TAB=git DEVHUB_SNAPSHOT=<path>.png`, see the `build-and-run` skill).

The scripts stop only the build of this repository (by its path). Another app called DevHub on the same machine keeps running.

## Layout

Modules, one direction: `Composition → Presentation → Domain ← Data`; Presentation also uses UI and, for previews only, Mocks. The compiler enforces the direction. The full contract is in `docs/ARCHITECTURE.md`, the short rules in `.claude/rules/`, the extra checks in `Scripts/check-layers.sh`.

| Path | Purpose |
|---|---|
| `DevHub/` | `DevHubApp.swift` (`@main`, `@NSApplicationDelegateAdaptor(AppContainer.self)`), `Assets.xcassets` |
| `Packages/DevHubKit/Sources/DevHubDomain` | models, values, ports, policies, use cases, errors, `Ports`, `UseCases` |
| `Packages/DevHubKit/Sources/DevHubData` | live repositories, `ShellRunner`, parsers, `Ports.live(shell:)`; AppKit only in `Workspace/`, Network.framework only in `Network/MockServer/`, AVFoundation and ImageIO only in `Media/` |
| `Packages/DevHubKit/Sources/DevHubMocks` | `Mock*Repository`, `MockData`, `InMemoryKeyValueStore`, `Ports.mock()` |
| `Packages/DevHubKit/Sources/DevHubUI` | shared SwiftUI blocks, `Theme`, `Tint`, formatters, hints |
| `Packages/DevHubKit/Sources/DevHubPresentation` | stores, row models and mappers, views, events, `PresentationAssembly`, `AppWindows` |
| `Packages/DevHubKit/Sources/DevHubComposition` | `AppContainer`, `Debug/DebugLaunch` (headless switches, Debug builds only) |
| `Packages/DevHubKit/Sources/DevHubTestSupport` | one `Spy<Port>` per port, `Ports.spies()`, test helpers, sample values |
| `Packages/DevHubKit/Tests` | `DevHubDomainTests`, `DevHubDataTests`, `DevHubUITests`, `DevHubPresentationTests` |
| `Scripts/` | build, test, layer and anonymity checks, run, install, smoke, launcher, `ai/` hooks |
| `docs/` | `ARCHITECTURE.md`, `STATUS.md`, `SPEC.md`, `extensions.md`, `customization.md`, `testing.md`, `features/` (one page per tab), `adr/`, `examples/` |

## Conventions

### Swift

- No comments. Names and small functions carry the meaning. `// MARK: -` for file sections only.
- Domain, Data, Mocks and TestSupport are nonisolated by module default: never write `nonisolated` on a type there. UI, Presentation and Composition are MainActor by default. Never fix an isolation error with `MainActor.assumeIsolated`.
- `package` before every declaration another module uses, including `package init`, `package var body` and `package static let`. `public` only in `DevHubComposition`.
- `guard` for early exit. `== false` instead of `!`.
- A `[weak self]` closure starts with `guard let self else { return }` on its own line; no `self.` after that.
- Member order: environment and dependencies, `let` inputs, `@State`, `body`, private computed properties, private functions.
- Default parameter values only for cosmetic view inputs (`tint`, `size`), `@ViewBuilder` closures, and a `package init` that copies a memberwise init.
- One top-level type per file, the file name is the type name; an extension of another type lives in `<Type>+<Concern>.swift`.
- Multi-line calls: first argument on a new line, closing `)` on its own line.

### Architecture

- One `@Observable final class <Feature>Store` per feature. It owns the feature state and every mutation. It never holds another feature's store: reads go through a lookup protocol in `Shared/`, changes through a use case, and the owner refreshes on an `AppEvent`.
- Real data enters only through a Domain port. Every process goes through `ShellRunner`, so it lands in the command log and the Output panel. Never `Process` elsewhere, never on the main actor.
- Every failure is visible: `ActivityLog.log(…, outcome: .failure)`. No silent `catch`.
- Secrets: a token is read for one request and dropped; `security` output is never recorded; log lines pass through `LogRedactor`.
- Nothing project-specific in Swift: no project name, path, bundle ID, host or branch name. Such facts come from `.devhub/` config (`docs/extensions.md`). Sample data uses one vocabulary (`Example App`, `com.example.app`, `ABC-123`, `github.com/example/app`, `example://`), listed in `.claude/rules/anonymity.md`.

### Tests

Full guide: the `testing` skill.

- Swift Testing. `@Suite struct <Type>Tests`, one per type, in `<Type>Tests.swift`; folders mirror `Sources/`; `@testable import <Module>`.
- Spies from `DevHubTestSupport` (`Ports.spies()`), fixtures in `Fixtures/<Thing>Fixture`, store samples in `Stores/Samples/<Thing>Sample`, files only through `TemporaryDirectory`.
- No `Task.sleep`; `waitUntil { … }` for fire-and-forget work. Never assert on locale or clock text.
- Integration suites: `.tags(.integration)` and a name ending in `IntegrationTests`.

### UI

Full reference with code: the `ui-components` skill.

- Panel 720 × 820 by default, resizable, minimum 640 × 560. Layouts stretch; no fixed widths for rows or screens. Horizontal padding 14, row vertical padding 7 to 8, dividers inset 56.
- Rows reveal actions on hover without a layout change. `IconButton` for icon actions, `OverflowMenu` for the rest, the same actions in `.contextMenu`.
- Every icon without text has a hover hint (`IconButton(help:)` or `.hint(_:)`), never `.help`. Buttons and tags are never cut.
- Destructive actions confirm inline inside the row (`InlineConfirmation`). No alerts, no sheets.
- Light scheme forced on the panel window (`WindowAppearance(name: .aqua)` plus `.colorScheme(.light)`). Never set `NSApp.appearance`.
- Colours only through `Theme` tokens and `Tint` in row models. No hex values outside `Theme`.
- Monospaced font for paths, file names, hashes and commands.
- Every screen ends with `#Preview { XView().previewEnvironment() }`; every row with `#Preview { XRow(model: .preview, …) }`.
- The UI stays responsive. This holds for every feature, not only for the redesign. A new feature adds no heavy work to the main thread: parsing, diffs, file reads, Markdown, large sorts and every process run off the main actor (`@concurrent`, a repository, `ShellRunner`). A `body` does not build a large model on each change; a model is kept and built again only when its inputs change (ADR 021). A feature that touches the request window or a long list runs the bench of ADR 022 D14, or the check by hand, and is not slower than `main`.

## Plain English

Documentation, UI text, hints, commit messages and the changelog use short sentences and common words. No idioms, no metaphors. A technical term stays exact.

## Memory between sessions

- `CHANGELOG.md`: what changed, newest first. Every session that changes code adds lines under `[Unreleased]`. The stop hook blocks a session that changed `DevHub/`, `Packages/`, `Scripts/`, `.github/` or `.claude/rules/` without touching the changelog.
- `docs/STATUS.md`: stage, what is real per screen, decisions that must not be undone, next steps, known gaps.
- `docs/adr/001-port-from-main-devhub.md`: one step log row per commit on `main` (hash and what it did). A commit cannot hold its own hash, so its row lands in the next commit.

## Git

One feature is one commit on `main`. Features reach `main` only through `git merge --squash`.

1. Start the feature on a branch: `git switch -c <topic>` from `main`.
2. Commit on the branch after every finished step. The branch may have many commits.
3. When the feature is done and build, tests, the anonymity check and the smoke check are green, squash it into `main`:

   ```sh
   git switch main
   git merge --squash <topic>
   git commit
   git branch -D <topic>
   ```

4. Run `Scripts/check-anonymous.sh` again (it reads the new commit message), then push `main`.

- The squash commit is a conventional commit (`feat:`, `fix:`, `docs:`, `refactor:`, `chore:`) with a plain English body about the whole feature. Replace the list of branch commits that git puts into the message.
- No merge commits on `main`: no `git merge` without `--squash`, no `--no-ff`, no `merge:` commits.
- A small change that is not a feature (a doc fix, a step log row) may be one commit on `main` directly.
- `git branch -D` is needed because git does not count a squashed branch as merged.
- A half-done feature is not reachable from the UI.
- Never force-push. Commits that are already pushed stay as they are, merge commits too.

## Skills

- `add-feature`: add a screen or tab end to end through the modules, with tests.
- `add-use-case`: policy or use case, lookup protocols, events, use case tests.
- `data-layer`: repositories, `ShellRunner`, the command log and the Output panel, runners, parsers, persistence, `Ports.live`, mocks.
- `code-host`: the `CodeHostRepository` port for GitHub (`gh`) and GitLab (`glab`), host words, capabilities, `git.host` config.
- `testing`: Swift Testing conventions, spies, store harness, fixtures, integration suites.
- `ui-components`: DevHubUI blocks, row model and mapper pattern, formatters, `Tint`, spacing.
- `xcode-toolchain`: `xcodebuild`, `simctl`, DerivedData, product lookup, signing trap, log streams, Xcode attach.
- `panel-window`: status item, panel, main window, pin, position, appearance, hints, hot key.
- `extensions`: the `.devhub/` config (actions, scripts, launch profiles, custom tabs) and how to extend the schema.
- `build-and-run`: build scripts, smoke check, debug launch switches, common failures.
- `update-docs`: end-of-session pass over changelog, status, ADR step log, feature pages, this file and the skills.

Every skill describes the package code. When a change makes a skill wrong, fix the skill in the same session (`update-docs`).
