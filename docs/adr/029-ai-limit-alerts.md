# ADR 029. AI limit alerts

Date: 2026-12-05. Status: accepted, build step and late step done on the branch `feat/usage-alerts`. Brief F3 of `docs/feature-plan.md`.

## Context

DevHub reads the plan limits of Claude Code and Copilot every 5 minutes from app start, also while the panel is closed (`UsageStore`, `ClaudeUsageRepository`, `CopilotUsageRepository`). The chip in the header shows the numbers, but only when you look at it. When a limit is close to its end, you learn it when the tool stops. When the limit has refreshed, nothing tells you that you can go on.

The usage read stays as it is: no new read, no new host, no new process.

What the reads give:

- Claude: the limits `five_hour` ("Session"), `seven_day` ("Week · all") and one `seven_day_<model>` limit per model ("Week · Opus"). Each has a used fraction and a reset time. The reset time is empty while a window has not started (no use since the last reset).
- Copilot: one limit `premium` ("Premium") with the reset date of the month, or no limit for an unlimited plan.

## Decisions

### D1. Two fixed steps

An alert comes at 80 % and at 95 % of a limit. The steps are constants in `UsageAlertPolicy.steps`. A picker in Settings is a later wish (feature plan, section 6). The percent is the rounded value that the chip shows, so 79.6 % gives the 80 % alert and the alert shows the same number as the chip.

When one read jumps over both steps (50 % to 97 %), one alert comes, for the higher step.

### D2. One alert per step and per window

A window of a limit is known by the provider, the limit id and its reset time. Each window keeps the highest step that was sent. A new window starts when the reset time changes by more than 10 minutes, or when it becomes empty or appears. The 10 minutes let a reset time that moves by a few seconds between reads stay the same window.

A limit without a reset time never gets a new window. So that it can alert again after its use went down, its sent step is cleared when the use drops below 80 %.

### D3. "Refreshed" only after an alert

When a new window starts and the window that ended had a reset time and an alert, one "refreshed" alert comes. A window without an alert ends in silence. A limit without a reset time gets alerts but never "refreshed".

### D4. Claude and Copilot apart

The state keys are `<provider>/<limit id>` (`claude/five_hour`, `copilot/premium`). The policy runs once per provider and touches only the keys of that provider. A provider that is off, or whose read failed, is not checked, and its state stays as it was.

A limit that is missing from a read is kept until its reset time has passed, so a limit that comes back in the same window does not alert again. After that it is dropped.

### D5. The state is saved

`UsageAlertState` is `Codable` and saved through `KeyValueStore` under `usage.alerts` after every change. A restart reads it, so an alert of the current window is not repeated.

### D6. Where the work runs

`UsageAlertPolicy` is a pure function in `DevHubDomain`. `UsageAlertStore` (`Features/UsageAlerts/`) runs it on the main actor once per usage read: a few limits, no file and no process. It saves the state only when it changed, logs each alert to `ActivityLog` and hands a `UsageAlertNotice` (title, body, refresh flag) to a `deliver` closure. `PresentationAssembly` builds the closure over `Notifier.notify(_ notice:)` (`Notifier+UsageAlert`), which calls `notify(.usageLimits, …)` with ⏳ for a step, 🔋 for "refreshed" and the target `.aiSessions`, so a click opens the AI tab. `AIActivityStore` of ADR 028 holds the `Notifier` itself; the closure here kept the build step free of the wiring files.

`UsageStore` has one closure `onRead`. It gets each successful read of one provider, `(usage, nil)` or `(nil, copilot)`, so a failed read or a provider that is off checks nothing. `PresentationAssembly` sets it to `UsageAlertStore.check`. Neither store holds the other.

Texts, from `UsageAlertNoticeMapper`:

- "Claude session limit: 85% used", body "Resets in 2h 15m."
- "Claude week limit (Opus): 96% used"
- "Copilot premium limit: 80% used" (no body without a reset time)
- "Claude session limit refreshed", body "Now 0% used."

### D7. Build step and late step

The build step adds the Domain files, the store, the mapper and their tests. The store is not reachable yet. The late step adds the notification kind "AI limits" (`NotificationKind`, `NotificationKindText`, `NotificationSymbol`), the store in `PresentationAssembly` and `StoreHarness`, and the lines in `UsageStore` that hand every new usage value to the alert store.

## Consequences

- With "Show usage for: Off" DevHub reads no usage, so no alert comes.
- An alert can come up to 5 minutes late: the read interval of `UsageStore`.
- A window that started and ended between two reads is not seen.
- No new dependency, executable, host or permission.

## Step log

| Commit | What |
|---|---|
| `792aa73` | Build step: `UsageAlertPolicy`, `UsageAlert`, `UsageAlertState`, `UsageAlertStore`, `UsageAlertNoticeMapper` and their tests |
| `356ecc9`, `e8ef843` | This ADR and the changelog line |
| `1f36702` | Late step: the kind `usageLimits` ("AI limits") with its switch, `NotificationSymbol` ⏳ and 🔋, the store in `PresentationAssembly` and `StoreHarness`, `UsageStore.onRead`, the store tests over `StoreHarness` |
