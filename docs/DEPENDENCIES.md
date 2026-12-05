# Dependencies and tools

Last reviewed: 2026-12-05 (ADR 025: what an AI launch gives the AI tool). Before that 2026-11-15 (ADR 016 D7: the login `zsh` read for `jira`). The rule for changes: `.claude/rules/dependencies.md`. The check: `Scripts/check-dependencies.sh`, run by `Scripts/build.sh` and CI (`dependencies: ok`).

## Libraries

None. `Package.swift` has only local targets, the Xcode project references only `Packages/DevHubKit`, and the repository has no `Package.resolved`, `Podfile`, `package.json`, `Brewfile` or lock file. The check fails when one appears.

If a library is ever needed, the owner decides, and the first choice is a copy of its source in `Packages/Vendor/<name>/` with `LICENSE` and `VERSION` (version, source URL, commit): no registry and no network at build time.

## Network calls that DevHub makes itself

| Call | When | What leaves the Mac | Off switch |
|---|---|---|---|
| `GET https://api.anthropic.com/api/oauth/usage` (`AnthropicUsageRepository`) | on panel open and every 5 minutes while it is open, when "Show usage for" includes Claude | the Claude Code OAuth token from the keychain item `Claude Code-credentials` or `~/.claude/.credentials.json`, in the `Authorization` header; nothing else | Settings → AI usage → Show usage for: Off or Copilot only |
| `GET https://api.github.com/copilot_internal/user` (`GitHubCopilotUsageRepository`) | the same, when the choice includes Copilot | the token from `gh auth token`, else from the keychain item `copilot-cli` | Settings → AI usage → Show usage for: Off or Claude only |
| The mock server (`LocalMockServer`, `HTTPForwarder`) | while a simulator app runs with the mock server on | listens on 127.0.0.1 only; forwards the requests of the app to the upstream of the project config and the launch profile, nothing else | Network tab: mode off |

The clipboard history (ADR 032) sends nothing anywhere and starts no process. It keeps its files in one folder in the Application Support folder of DevHub (`history.json`, `images/`, `thumbnails/`; folder mode 0700, file mode 0600, left out of backups, not encrypted) or, with "Keep the History in Memory Only", the images of the items that are not pinned in a temporary folder. It is off until the user turns it on in the tool.

A token is read for one request and dropped. The output of `security` and `gh auth token` is never recorded. Log lines and recorded requests pass `LogRedactor` and `NetworkRequestRedactor`. Links such as `claude.ai/settings/usage`, `github.com/settings/copilot` and the pages of the code host open in the browser with `open`; DevHub sends nothing to them.

## Executables that DevHub starts

Every process goes through `ShellRunner`. It sets `TelemetryOptOutPolicy.environment` for the child: `DO_NOT_TRACK=1`, `HOMEBREW_NO_ANALYTICS=1`, `GH_TELEMETRY=false`, `GH_NO_UPDATE_NOTIFIER=1`, `CIRCLE_NO_TELEMETRY=1`, `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1`. A tool is found on `PATH` plus `/opt/homebrew/bin`, `/usr/local/bin` and `~/.local/bin`. DevHub installs none of them, except `ffmpeg` from the button in Utils. The version is the one the user installed (Settings → Doctor shows it); a tool the user installs cannot be pinned, so the table names the minimum DevHub checks.

| Executable | Comes from | Used for | Talks to | Telemetry and update checks | Status |
|---|---|---|---|---|---|
| `git` | Xcode command line tools | Git, worktrees, branches, stashes; the update check (`fetch`, `merge-base`, `log`) in the build clone | the remotes of the repository, with the user's SSH or HTTPS login | none | in use before the policy |
| `xcodebuild`, `xcrun` (`simctl`, `devicectl`), `xcode-select`, `xed` | Xcode | Build & Run, simulators, devices, logs, schemes | Apple, only for the signing of a device build, with the Apple ID in Xcode | Apple's own | in use before the policy |
| `open`, `osascript`, `security`, `defaults`, `ditto`, `du`, `ps`, `pgrep`, `mdfind`, `grep`, `plutil`, `rm`, `sh`, `zsh` | macOS | open apps and links, Xcode attach, keychain reads, app data, folder sizes, disk cleanup, scripts, the detached start of `Scripts/update.sh` (`zsh`) | local only | none | in use before the policy |
| `python3` | Xcode command line tools | the example scripts in `docs/examples/devhub`, two repository scripts | local only | none | in use before the policy |
| `gh` | Homebrew, the user's install | GitHub pull requests, checks, notifications, the Copilot token | api.github.com, or the GitHub Enterprise host of the repository, with the user's login | both off through `GH_TELEMETRY=false` and `GH_NO_UPDATE_NOTIFIER=1` | in use before the policy |
| `glab` | Homebrew, the user's install | GitLab merge requests | the GitLab host of the repository, with the user's login | an update check once a day; no environment variable, turn it off once with `glab config set check_update false` | in use before the policy |
| `circleci` (1 or newer; 1.14.0 checked) | Homebrew, the user's install | CircleCI workflows, jobs, steps, artifacts, runs of a branch, flaky tests | circleci.com, with the user's login | telemetry off through `CIRCLE_NO_TELEMETRY=1`; the update check off through `CIRCLE_NO_UPDATE_CHECK=1`; no prompt and no spinner through `CIRCLE_NO_INTERACTIVE=1` and `CIRCLE_SPINNER_DISABLED=1`; `NO_COLOR=1` | in use before the policy; the upgrade to 1.14.0 approved by the owner on 2026-11-07 (ADR 015) |
| `claude` | npm, the user's install | Write with AI, Explain, Fix with AI, AI sessions | api.anthropic.com, with the user's login; the prompt holds the diff, the build errors or the crash report the user asked about. An AI launch (ADR 025) also gives the tool the session folder with `--add-dir`: the tool may read and send the attachments there (a build log, a copy of the crash report, pictures of failed tests), each listed in the launch card before the launch; text files are masked by `LogRedactor` first. Remote Control (`--remote-control`) is off by default; when the user turns it on, the session is reachable from the user's other devices through the account of the tool | Statsig, Sentry, auto-update and feature flags off through `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1` for the runs DevHub starts; a session in the terminal uses the user's own shell environment. A text run (Write with AI, Explain) adds `--setting-sources project,local --no-session-persistence`: it loads the setup of the project and not the user's global hooks, plugins, MCP servers and claude.ai connectors, unless "Full context" of the place is on in Settings → AI usage (ADR 027) | in use before the policy |
| `copilot` | npm, the user's install | the same with Copilot CLI; an AI launch gives it the session folder with `--add-dir`, as for `claude` | GitHub, with the user's login | no documented opt-out variable for Copilot CLI; the `gh` opt-out does not cover it; the Copilot settings on GitHub control the data use | in use before the policy; the owner may remove it |
| `code`, `cursor`, `zed` | the editors of the user | "Open in Editor" for the editor chosen in Settings | local | their own, outside DevHub | in use before the policy |
| `ffmpeg`, `ffprobe` | Homebrew | Utils → Compress Video | local only | none | in use before the policy |
| `brew` | Homebrew | `brew install ffmpeg` from the button in Utils; Utils → Environment (ADR 033): the read-only `brew --prefix`, `--version`, `list --formula --versions`, `list --cask --versions`, `leaves --installed-on-request`, `info --json=v2 --installed`, and `outdated --json=v2` by the button "Check for Newer Versions" only. Never `upgrade`, `update`, `uninstall`, `cleanup`, `tap`, `services`. The list is `HomebrewCommandPolicy`; the repository refuses other arguments | `brew install` and `brew outdated`: formulae.brew.sh and GitHub, for the formula list and the bottle. The read-only commands: local only | analytics off through `HOMEBREW_NO_ANALYTICS=1`; for the Environment calls also `HOMEBREW_NO_AUTO_UPDATE=1` (no update of the formula list) and `HOMEBREW_NO_ENV_HINTS=1` | in use before the policy; the Environment commands approved 2026-12-05 (feature plan, decision 5) |
| `swift`, `ruby`, `node`, `pod`, `bundle` | Xcode (`swift`), macOS or Homebrew (`ruby`), the user's own install (`node`, `pod`, `bundle`) | Utils → Environment (ADR 033): only the version print (`--version`), by the full path, with a limit of 5 seconds. Never another argument | local only: a version print sends nothing and reads no project file | none | approved 2026-12-05 (feature plan, decision 5); not pinned: the tool shows the version that is installed |
| `jira` (jira-cli 1.7.0 checked) | Homebrew, the user's install (`brew install jira-cli`) | Utils → Tickets: the tickets, details, a status move, assign, comment | the Jira server of its own config file `~/.config/.jira/.config.yml`, with the user's token from the keychain item `jira-cli`, `~/.netrc` or `JIRA_API_TOKEN`; after a login failure DevHub reads `JIRA_API_TOKEN`, `JIRA_AUTH_TYPE` and `JIRA_CONFIG_FILE` from a login `zsh` (`~/.zshrc`) and passes them to that one `jira` call, never storing or recording them (ADR 016 D7) | none documented or found in the source (MIT, open) | approved 2026-11-07 (ADR 016) |
| `lsof` | macOS (`/usr/sbin/lsof`) | Utils → Ports: which process listens on which TCP port (`lsof -nP +c0 -iTCP -sTCP:LISTEN -F`), and the folder of those processes (`lsof -a -p <pids> -d cwd -Fn`). `-nP` means it asks no name server. Stop and Force Stop send a signal through `kill(2)`, no executable (ADR 031) | local only | none | approved 2026-12-05 (ADR 031); it comes with macOS, so it has no version of its own to pin |

The scripts and commands of a `.devhub` folder run whatever the user wrote there. They are the user's own code, not a dependency of DevHub. Settings → Doctor prints install commands (`brew install …`, `npm install -g …`) as text and runs none of them.

## Repository tooling

| Tool | Used by | Talks to | Pinned |
|---|---|---|---|
| `actions/checkout` | `.github/workflows/ci.yml` | github.com, from the runner | commit SHA `11d5960a326750d5838078e36cf38b85af677262` (v4.4.0); the check fails on a tag or a branch |
| GitHub-hosted runner `macos-26` | `ci.yml` | GitHub; the image brings Xcode, git and gh | by GitHub; the CI steps start no network tool |
| `python3`, `osascript` | `Scripts/ai/*.sh`, `Scripts/generate-example-config.sh` | local only | the system versions |
| `git`, `codesign`, `ditto`, `pkill`, `pgrep`, `open` | `Scripts/install.sh`, `Scripts/update.sh` | `git` talks to the `origin` of this repository (clone, fetch); the rest is local | the system versions |
| Claude Code hooks | `.claude/settings.json` | the two scripts in `Scripts/ai/` | — |

## Changing this list

Follow `.claude/rules/dependencies.md`: the risk analysis, the owner's "yes", the pin, a row here, the line in the allowlist. A row that the owner approved gets "approved <date>" in the Status column.
