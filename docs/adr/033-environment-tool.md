# ADR 033. Environment tool in Utils

Date: 2026-12-05. Status: accepted, build step and late step on the branch `feat/utils-environment`. Brief F9 of `docs/feature-plan.md`.

## Context

When a tool works in the terminal but not in DevHub, or the terminal runs another copy of a tool than expected, the reason is in the setup of the Mac: the folders of `PATH`, the shell start files, Homebrew, the selected Xcode. Settings → Doctor answers one question: can DevHub run its tools. It does not explain why the terminal picks a tool, and it has no room for long lists.

## Decisions

### D1. A tool in Utils, not a larger Doctor

Doctor stays a short pass or fail list inside the Settings form. The new tool "Environment" in Utils shows what is on this Mac, with long lists, a filter and plain explanations. Doctor gets one row, "Open Environment" (late step). Both read versions the same way (`DoctorPolicy.version(from:)`, a run by the full path with a limit of 5 seconds), and the tool list of Environment reuses the `DoctorTool` entries of Doctor where a tool is in both, so both show the same numbers.

### D2. Two environments

An app that starts from Finder does not read the shell files, so its `PATH` is short. The tool shows both:

- **Terminal.** One login `zsh` read through `LoginShellVariables` with a limit of 10 seconds (the same login shell read as decision 81: `zsh -lc` that also reads `~/.zshrc`, not an interactive shell). The repository gets its own `LoginShellVariables` that starts with the `PATH` that macOS gives a new terminal window (`/usr/bin:/bin:/usr/sbin:/sbin`), so the Homebrew folders that `ShellRunner` adds for its own runs do not hide a missing line in the shell files. The read is recorded as `secret` in the Output panel, as today.
- **DevHub.** The `PATH` of the app process. DevHub also looks in `/opt/homebrew/bin`, `/usr/local/bin` and `~/.local/bin` (`PathToolLocator`), and the screen says so.

For a shell other than `zsh` the terminal `PATH` is not read; the screen says this and shows the `PATH` of DevHub. When the read fails or times out, a notice says so and the tools are looked up along the `PATH` of DevHub.

### D3. Tools

A fixed list in `DevEnvironmentToolPolicy` (groups Apple, languages, package tools, code hosts and AI, other). A tool is looked up along the terminal `PATH` with file checks, never with `which`. Every copy is kept: the first one is the one that the terminal runs, the others are hidden behind it. Two paths that lead to the same file (a link) count as one copy. The DevHub copy comes from `ToolLocating`. The version is read from the terminal copy, and from the DevHub copy when it is another file; four tools at a time.

When `xcode-select -p` fails, `/usr/bin/git`, `/usr/bin/swift`, `/usr/bin/python3`, `/usr/bin/xcodebuild` and `/usr/bin/xcrun` are not run: they are only starters of the developer tools, and a run would open the install dialog of macOS.

`ToolOriginPolicy` names where a copy comes from by its real path (after links): Xcode, the Command Line Tools, macOS, Homebrew, a global npm folder, a version manager (nvm, rbenv, pyenv, asdf, mise and others), the home folder.

### D4. Problems

`DevEnvironmentFindingPolicy` makes one finding per problem: a `PATH` folder that is missing, there twice, not a folder, or an empty entry (it means "the current folder"); a tool with more than one copy; a tool that the terminal finds and DevHub does not; `xcode-select` pointing at the Command Line Tools or at nothing; Homebrew missing or its folder not in the terminal `PATH`; a shell file that changes `PATH` but is not read in a new terminal window. No finding is an error of DevHub. The comparisons with DevHub are left out while the terminal `PATH` is unknown.

### D5. Shell files

For `zsh`: `/etc/zshenv`, `~/.zshenv`, `/etc/zprofile`, `~/.zprofile`, `/etc/zshrc`, `~/.zshrc`, `/etc/zlogin`, `~/.zlogin`, then `/etc/paths` and `/etc/paths.d/*`. For `bash`: `/etc/profile`, the first of `~/.bash_profile`, `~/.bash_login`, `~/.profile`, and `~/.bashrc` (not read by a login shell). The files of the other shell are checked too: when one of them changes `PATH`, it is a finding. A file that a read file loads with `source` or `.` counts as read. `ZDOTDIR` is not followed.

Only two kinds of lines are kept: a line that changes `PATH` (`PATH=`, `path+=`, `path=(…)`, `brew shellenv`, `path_helper`, an `eval` of an `init` or `env` of a version manager) and a line that loads another file. Each kept line passes `LogRedactor`. The rest of a file is never kept or shown: a shell file can hold tokens. A file is read up to 1 MB.

### D6. Homebrew commands

`HomebrewCommandPolicy` holds the full list, and a test pins it. Every call gets `HOMEBREW_NO_ANALYTICS=1`, `HOMEBREW_NO_AUTO_UPDATE=1` and `HOMEBREW_NO_ENV_HINTS=1`. The repository refuses any other `brew` arguments.

| Command | Use | Network |
|---|---|---|
| `brew --prefix`, `brew --version` | the prefix and the version | no |
| `brew list --formula --versions`, `brew list --cask --versions` | what is installed | no |
| `brew leaves --installed-on-request` | "Installed by you" | no |
| `brew info --json=v2 --installed` | the descriptions | no: `man brew` (Homebrew 7.0) says that `HOMEBREW_NO_AUTO_UPDATE` turns off the update checks of the API data, so the formula list on disk is used |
| `brew outdated --json=v2` | "Check for Newer Versions", by the button only | yes: it may fetch the formula list from formulae.brew.sh and the taps from GitHub |

`brew config` of the brief is not used: the prefix comes from `brew --prefix`, and the other facts of the Problems card come from the file checks. DevHub never runs `install` (except the `ffmpeg` button that exists), `upgrade`, `update`, `uninstall`, `cleanup`, `tap`, `services` or `doctor`. For a newer version the screen shows `brew upgrade <name>` to copy.

The Homebrew section loads when its card opens, so the brew calls never run when the card stays closed.

### D7. When it reads

Everything is read when the tool opens the first time and on Refresh, and kept for the app run. The toolbar shows the age of the read ("Read 5 min. ago"), updated once per minute. There is no timer and no poll. The sections load apart: the shell files and `xcode-select` come first, then the `PATH` folders and the tools; Homebrew waits for its card.

### D8. Off the main thread

Every file check, file read and parse runs in `ShellDevEnvironmentRepository` (`@concurrent` functions for the folders and the shell files); every process runs through `ShellRunner` or `ShellScriptRunner`. The store gets ready values and builds its row models once per change of a section. A `body` only filters the kept models by the filter text.

### D9. New executables

With the owner's consent of 2026-12-05 (feature plan, section 5, decision 5): `swift`, `ruby`, `node`, `pod` and `bundle`, run only with their version argument, and the read-only `brew` commands of D6. `docs/DEPENDENCIES.md` records them.

## Consequences

- One new port, `DevEnvironmentRepository`, with a mock and a spy. The late step adds it to the wiring files, `UtilityID.environment`, `UtilityCatalog` and the Doctor row.
- The version runs show in the Output panel as commands, like the Doctor runs. The read-only `brew` calls of `HomebrewCommandPolicy.reads` are reads there (hidden unless "Show reads"); `brew outdated` stays an action, because it may use the network.

## Step log

| Commit | What it did |
|---|---|
| `a28afc3` | F9: the Environment tool (PATH audit, tool origins and versions, Homebrew reads, shell files), the Doctor row, the brew read kinds. |
