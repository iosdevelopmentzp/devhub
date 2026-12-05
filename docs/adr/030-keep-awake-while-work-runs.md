# ADR 030. Keep awake while work runs

Date: 2026-12-05. Status: accepted, build step and late step done on the branch `feat/keep-awake-auto`. Brief F5 of `docs/feature-plan.md`.

## Context

Keep awake on Home is a switch by hand. While it is on, `KeepAwakeStore` holds one IOKit power assertion through the port `SleepPreventing`: `PreventUserIdleSystemSleep`, or `PreventUserIdleDisplaySleep` when the user chose Keep Display On (decision 109). A long build, a test run or an AI session that works alone stops when the Mac goes to sleep, unless the user remembered the switch.

DevHub already knows when this work runs: `BuildStore` posts `AppEvent.buildStarted` and `buildFinished`, `AIActivityStore` (ADR 028) posts `aiActivityChanged` when the count of working or waiting sessions changes and gives the states through `AIActivityLookup`. `TestRunsStore` posted nothing.

## Decisions

### D1. Four reasons, one policy

`KeepAwakeReason` (Domain) has the cases `manual`, `build`, `tests` and `aiSession`. `KeepAwakePolicy` (Domain) is pure:

- `activeReasons(isManualOn:isBuilding:isTesting:aiStates:)` gives the reasons that run now. An AI session counts only in the state `working`. A session that waits for the user (`needsPermission`, `needsAnswer`), a finished one and an idle one do not count.
- `allowedReasons(_ settings:)` gives the reasons that the settings allow. `manual` is always allowed.
- `decision(active:allowed:)` is `.hold(reason)` with the first reason in the order of `KeepAwakeReason.allCases`, or `.release`. So the switch by hand comes first, then a build, then tests, then an AI session.
- `releaseDelay` is 30 seconds.

### D2. The store follows events, one assertion

`KeepAwakeStore` keeps the same one assertion as before. `heldReason` is the reason of the assertion that is held now, or nil. `isActive` stays the switch by hand, so the status menu, the ⌘K palette and the menu of the chip still show the switch.

The store counts the running builds by simulator ID (`buildStarted`, `buildFinished`) and the running test runs by worktree ID (the new `AppEvent.testRunChanged(worktreeID:isRunning:)`). On `aiActivityChanged` it reads the states from `AIActivityLookup`. On each of these events it asks the policy again.

- `.hold(reason)` cancels a waiting release. When the reason is new, the store gives the assertion back and takes a new one with a name for that reason ("DevHub: Keep Mac awake during a build"), so `pmset -g assertions` says why the Mac is awake.
- `.release` starts one delayed task. After 30 seconds it gives the assertion back. A new reason in that time cancels the task, so two builds in a row keep one assertion and do not flap.
- When the user turns the switch by hand off and no other reason runs, the assertion goes at once. When a build still runs, the build keeps the Mac awake and the log says so.

A failed assertion is logged as before. For the switch by hand it also turns the switch off.

### D3. The display follows the user's choice

The work reasons use the mode that the user chose with Keep Display On: `PreventUserIdleSystemSleep`, or `PreventUserIdleDisplaySleep` when Keep Display On is on. A change of the mode while the assertion is held replaces it at once, for every reason. A closed lid still sends the Mac to sleep: a mode for a closed lid needs an administrator, and DevHub does not ask for it.

### D4. Three settings

`AppSettings` has `keepsAwakeDuringBuilds`, `keepsAwakeDuringTests` and `keepsAwakeWhileAIWorks`. All are on by default, also on battery (owner decision 6 of 2026-12-05). Settings → General shows them as "Keep the Mac awake during builds", "… during test runs" and "… while an AI session works". A switch that is turned off counts at the next event of the store, for example the end of the build that runs.

### D5. The chip names the reason

`KeepAwakeCardMapper.model(isActive:keepsDisplayOn:heldReason:)` builds the chip: "Awake" for the switch by hand, "Awake: build", "Awake: tests", "Awake: AI session". The chip has the orange tint and the cup or the display icon whenever an assertion is held. The hint says what holds the Mac, that it can sleep 30 seconds after the work ends, and what a click does: a click still turns the switch by hand on or off. The old `model(isActive:keepsDisplayOn:)` stays for the palette and treats the switch as the reason.

### D6. Where the work runs

No timer and no poll. The store reacts to events on the main actor: a few set operations and one call of a pure policy per event. `aiActivityChanged` comes only when the count of working or waiting sessions changes. The one delayed task sleeps with a tolerance of 6 seconds (20 % of 30 s) and ends after the release or when a new reason cancels it. The power assertion calls are the same as before.

### D7. Build step and late step

Both steps were done in one session (orchestrator decision). The build step added the Domain files, the store, the mapper, the chip, the settings rows, the two lines of `TestRunsStore` and the tests. The late step added `AppEvent.testRunChanged` with one `case .testRunChanged: break` in each store whose `switch` lists every event, the label in the tests' `AppEvent+Matching`, one line in `PresentationAssembly` (`keepAwake.connect(events:settings:ai:wait:)`, after `aiActivity` exists) and the test helper `ManualWait` with one line in `StoreHarness`. `connect` keeps the old `init` and its line in the wiring files unchanged.

## Consequences

- The menu bar icon (`StatusItemState.isKeepingAwake`) still follows the switch by hand only; it reads `isActive` in `AppWindows`. A build already has its own icon. When the icon should also show an AI session, `AppWindows` reads `isAwake` instead: one word in a phase file.
- A build or a test run that DevHub did not start (Xcode, a terminal) does not count.
- No new dependency, executable, host or permission.

## Step log

| Commit | What it did |
|---|---|
| `e3e122d` | F5: `KeepAwakeReason` and `KeepAwakePolicy`, the store follows builds, test runs and working AI sessions with a 30 s release, three switches in Settings → General, the chip names the reason, the menu bar icon follows every reason. |
