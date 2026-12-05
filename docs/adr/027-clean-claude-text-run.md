# ADR 027. Clean `claude` run for AI text

Date: 2026-12-05. Status: accepted, on the branch `feat/ai-clean-run`. The owner answered open question 3 of `docs/feature-plan.md` on 2026-12-05 (D2).

## Context

"Write with AI", "Explain" and every other run of `ai.textCommands` start `claude -p` in the folder of the project. Today the run loads the whole setup of the user: the global hooks, the plugins and their skills and hooks, the MCP servers of the user and the claude.ai connectors. A text run needs none of them. They make the run slower, cost tokens, and a global hook can add text to the prompt.

The owner's rule (2026-12-05): "When DevHub runs `claude` in a project, the project's own `CLAUDE.md` / `AGENTS.md`, `.claude/skills`, `.claude/rules` and project settings must still load. Only the user's global hooks, plugins and MCP servers are off." The `ANTHROPIC_*` variables stay for the child `claude`.

A second problem: DevHub started from an AI session (`Scripts/run.sh` in a terminal of Claude Code) inherits the variables of that session (`CLAUDECODE`, `CLAUDE_PID`, `CLAUDE_CODE_SESSION_ID`, `CLAUDE_CODE_ENTRYPOINT` and more) and passes them to every child process.

### The check of 2026-12-05

Claude Code 2.1.337 on the owner's Mac, with its global hooks (`PreToolUse`, `UserPromptSubmit`, `Stop`, `Notification`), five plugins of the user, four MCP servers of the user and about 50 claude.ai connectors. The folder is this repository: a `CLAUDE.md` that imports `AGENTS.md`, eleven skills in `.claude/skills`, three rule files in `.claude/rules`, and two project hooks (`SessionStart`, `Stop`). The environment is the one of a DevHub child: the variables of the parent session removed, `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1`. One short prompt asked for the instruction files, the skills and the MCP servers; the output was `stream-json` with `--verbose --include-hook-events`, so the `init` message lists the plugins, skills and MCP servers exactly.

- Old: `claude -p "<prompt>"`.
- New: `claude -p "<prompt>" --setting-sources project,local --no-session-persistence`.

| What | Old | New |
|---|---|---|
| project `CLAUDE.md` and the `AGENTS.md` it imports | loaded | loaded |
| project skills (`.claude/skills`, 11) | loaded | loaded |
| project rules (`.claude/rules`, 3) | loaded | loaded |
| project hooks (`SessionStart`, `Stop`) | ran | ran |
| servers of the project `.mcp.json` | loaded (when the project settings approve them) | loaded (when the project settings approve them), see below |
| global hooks (`~/.claude/settings.json`) | ran (`SessionStart`, `UserPromptSubmit`, `Stop`) | off |
| global plugins (5) and their skills and hooks | loaded | off |
| global MCP servers (`~/.claude.json`, 4) | loaded | off |
| claude.ai connectors (about 50) | loaded | off |
| global `~/.claude/CLAUDE.md` | loaded | loaded |
| a file that the global `CLAUDE.md` imports with `@` | loaded | not loaded |
| global rules (`~/.claude/rules`) | loaded | loaded |
| global skills (`~/.claude/skills`, 5) | loaded | **not loaded** |
| plugins that the organization manages | loaded | loaded (managed settings, not a user source) |
| built-in skills of Claude Code | loaded | loaded |
| tools in the request | 238 | 23 |
| run time, wall clock | 24.9 s | 9.5 s |
| time of the API calls | 21.4 s | 8.7 s |
| input tokens (cache write + cache read) | 55,182 | 34,641 |
| cost that the tool reports | 0.36 USD | 0.20 USD |

The project `.mcp.json` row: this repository has no `.mcp.json`, so a second folder with a `.mcp.json` and a project setting that approves it was checked with two control requests (`initialize`, `mcp_status`) and no prompt. With `user,project,local` the list had the four servers of the user, one plugin server and the project server. With `project,local` it had only the project server.

Answers to the three points of the brief:

1. `--setting-sources project,local` alone already leaves out the MCP servers of the user and the claude.ai connectors, although they are kept outside the settings files. `--strict-mcp-config` is not needed. It would also do harm: with `--mcp-config .mcp.json` it starts the servers of the project file even when the user never approved them, and without `--mcp-config` it turns the servers of the project off.
2. The global `~/.claude/CLAUDE.md` and the global rules still load without the `user` source. A file that the global `CLAUDE.md` imports with `@` does not. The global skills in `~/.claude/skills` do not load, and no flag of 2.1.337 loads them without the `user` source. `--add-dir ~` would load them as the skills of an added folder, but it also gives the run access to every file in the home folder, so it is not used.
3. The two project hooks run in every text run: about 0.07 s for `SessionStart` and 0.4 s for `Stop` in this repository. The output of a `SessionStart` hook goes into the prompt of the run (here a 2 KB preview of a 180 KB brief).

A folder under the temporary folder of Claude Code (`/private/tmp/claude-501/…`) did not load its `CLAUDE.md` and rules in either mode. A real project folder did. This does not change the decision.

## Decisions

### D1. The clean command

The default command of Claude Code for a text run is

```sh
claude -p "$(cat {prompt})" --output-format text --setting-sources project,local --no-session-persistence
```

- `--setting-sources project,local`: the settings of the project (`.claude/settings.json`, `.claude/settings.local.json`) load with their hooks, plugins and MCP approvals. The settings of the user, where the global hooks and the enabled plugins live, do not.
- `--no-session-persistence`: the run saves no session, so a text run does not show in the AI tab, and the AI activity reader (ADR 028) does not take it for a session.
- Not used: `--bare` (it does not read the login of a subscription and skips `CLAUDE.md`), `--settings '{"disableAllHooks":true}'` (it turns the project hooks off too), `--tools ""` and `--disable-slash-commands` (the project skills would not work), `--strict-mcp-config` (point 1 above).

### D2. One "Full context" switch per place

The owner's answer of 2026-12-05 to the table above: a session in a terminal (the AI launch button, ADR 025) always keeps the full setup, and F1 does not touch it. A one-shot text answer is clean by default, and every place that runs `ai.textCommands` has its own switch "Full context": the project setup plus the global skills, hooks, plugins and MCP servers of the user. There is no single global switch.

1. `AITextPlace` (Domain) names the places: `commitMessage` (Write with AI in the commit box), `newRequest` (Write with AI in the new request form), `explain` (Explain in the request details). `AITextStore.place(of:)` maps each `AITextTarget` to its place.
2. `AITextCommandPolicy.usesFullContextByDefault(_:)` gives the default of each place: `false` for all three today. A table test pins every place, and a test pins the list of places, so a new place must get a default.
3. `AppSettings.aiTextFullContext` (`[AITextPlace: Bool]`) keeps only the places that the user changed; `usesFullContext(_:)` falls back to the policy. Old saved settings and an unknown place decode without an error.
4. On: the old command, `claude -p "$(cat {prompt})" --output-format text`, with the whole setup of the user. Settings → AI usage gets one row per place (late step).

`GitSettingsPolicy` keeps the clean command as the default of `ai.textCommands`. `AITextCommandPolicy.command(_:fullContext:)` swaps it for the old command when the switch of the place is on, and `AITextStore` calls it for every run. The brief planned a `hasProjectMCPConfig` input and a check for `.mcp.json` in the repository. Point 1 of the check made both needless: the project settings already decide which servers of `.mcp.json` start.

### D3. What is never changed

A command from `ai.textCommands` in `.devhub/` is run as written, in both modes. The Copilot CLI command stays as it is: it has no such flags. A session that the AI launch button (ADR 025) opens in a terminal keeps the whole setup of the user.

### D4. The environment of a child `claude`

`AIToolEnvironmentPolicy` removes the variables that a parent Claude Code session leaves: `CLAUDECODE`, `CLAUDE_PID`, and every `CLAUDE_CODE_*` except `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC` and the login variables of the tool (`CLAUDE_CODE_OAUTH_TOKEN`, `CLAUDE_CODE_USE_BEDROCK`, `CLAUDE_CODE_USE_VERTEX`, `CLAUDE_CODE_USE_FOUNDRY`, `CLAUDE_CODE_SKIP_BEDROCK_AUTH`, `CLAUDE_CODE_SKIP_VERTEX_AUTH`, `CLAUDE_CODE_SKIP_FOUNDRY_AUTH`). Every `ANTHROPIC_*` variable stays. The policy runs in both modes.

`ShellRunner.environment` applies the policy to every child process, not only to an executable named `claude`. The text run starts `claude` through `/bin/sh -c "exec claude …"`, so the executable that `ShellRunner` sees is `/bin/sh`; an action or a script of `.devhub` can start `claude` as well. A child of DevHub never runs inside a Claude Code session of DevHub, so no child needs these variables. The variables of other tools are not changed.

### D5. An old `claude`

A version of `claude` that does not know a flag fails with "unknown option". The error of the run then says to update Claude Code or to turn on "Full context" for the place.

## Consequences

- A text run is faster and cheaper (the check: 9.5 s against 24.9 s, 0.20 USD against 0.36 USD) and no global hook adds text to the prompt.
- The project hooks still run in every text run; their cost is the project's own.
- The global skills of the user are not available in a clean text run. The owner accepted this: "Full context" of the place brings them back.
- No new executable, no new host.
- The bench of ADR 022 D14 was not run (orchestrator decision, 2026-12-05): the feature adds no view and no work on the main actor. The run already goes through `ShellRunner.stream`; the check is the run time above.

## Step log

| Commit | What it did |
|---|---|
| `6afe8d3` | F1: the clean one-shot claude run, the environment policy, the per-place Full context switches in Settings. |
