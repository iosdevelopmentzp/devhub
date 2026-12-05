# ADR 031. Ports tool in Utils

Date: 2026-12-05. Status: accepted, done (build step and late step; the tool is the last one in Utils).

## Context

A dev server that still runs from yesterday blocks its port, and the next start fails with "address already in use". To find it, the user opens a terminal, runs `lsof -i :3000`, reads the pid and runs `kill`. The owner wants this in DevHub: which process listens on which port, to which project it belongs, and a button that stops it (feature plan, F6).

Facts checked on this Mac (2026-12-05):

- `lsof -nP +c0 -iTCP -sTCP:LISTEN -FpctPn` lists every TCP socket that listens, for the processes of the user, in the field output of `-F`: `p` pid, `c` command name (full with `+c0`, spaces kept), `f` file descriptor (a new socket starts here), `t` `IPv4` or `IPv6`, `P` `TCP`, `n` the address and the port (`*:7000`, `127.0.0.1:11434`, `[::1]:7679`). A process that listens on every interface has one socket for IPv4 and one for IPv6 with the same `*:<port>`. `-n` and `-P` mean that `lsof` asks no name server and no service table. Without a match `lsof` exits with 1 and prints nothing.
- `ps -o pid=,lstart=,command= -p <pids>` gives the start time in a fixed C locale form (`Sun Nov 29 13:52:14 2026`) when `LC_ALL=C` is set, then the full command line. A pid that is gone is left out.
- `lsof -a -p <pids> -d cwd -Fn` gives the working folder of each process (`p<pid>`, `fcwd`, `n<path>`).
- Processes of macOS listen too: `ControlCenter` (AirPlay receiver, ports 5000 and 7000) under `/System/`, `rapportd` under `/usr/libexec/`.

## Decisions

### D1. Place

1. The tool is "Ports" in Utils (one line in `UtilityCatalog.tools`, the filter prompt "Filter ports"). The ⌘K palette lists it as every other tool.
2. New types start with `ListeningPort…` (`Ports` is the Domain type that holds every port of the app).

### D2. What is read

1. `LsofListeningPortRepository` (Data) runs the three commands of the context through `ShellRunner`. `ps` and the folder read run in parallel after the first `lsof`. All three are reads in the command log (`CommandKind`: `lsof` and `ps` are plain reads).
2. One row per pid, address and port. The IPv4 and IPv6 sockets of `*:<port>` are one row. `127.0.0.1:3000` and `[::1]:3000` of one process are two rows, because the address is part of the answer.
3. The list is read when the tool shows, on Refresh, and after a Stop (D4). Nothing polls.
4. A failed `ps` or folder read leaves the start time, the command or the folder empty; the list still shows. A failed `lsof` shows its error with Retry and goes to the activity log.

### D3. What a row says

`ListeningPortPolicy` (Domain) and `ListeningPortRowMapper` (Presentation):

| Part | Rule |
|---|---|
| port | the number, monospaced, at the start of the row |
| title | the process name and `pid <n>` |
| scope | `StatusBadge`: "this Mac only" (grey) for `127.*`, `::1`, `localhost`, `::ffff:127.*`; "open to the network" (orange, hint "Other devices in your network can connect to this port") for every other address, `*` included |
| owner | "DevHub mock server" (purple) for a port of DevHub itself; else the project or worktree whose folder holds the working folder of the process, the deepest one wins (a worktree inside a project folder wins over the project). Projects come from the project list, worktrees from `WorktreeLookup` |
| second line | the address (`every interface` for `*`), "started <time>", the full command, one line, cut in the middle, the full text in a hint |

### D4. Stop and Force Stop

1. `canStop` is false for DevHub itself (its mock server listens in the same process), for pid 1, and for a process whose command starts with `/System/` or `/usr/libexec/`. Such a row has no Stop; the hint says why.
2. Stop opens `InlineConfirmation` in the row: "Stop node (pid 4312)? Work that it did not save is lost."
3. `StopListeningProcessUseCase` reads the list again and sends the signal only when the same pid with the same start time still listens on the port. Otherwise it reports "already stopped" and sends nothing, so a pid that macOS gave to a new process is never hit.
4. The signal is SIGTERM through `kill(2)`; no executable. A process that is gone (`ESRCH`) is not an error.
5. One second after Stop the list is read again. Two seconds later it is read once more; when the same process still listens, the row offers "Force Stop" (SIGKILL) inline, with Cancel. Force Stop reads the list again one second later.
6. Every Stop and Force Stop goes to the activity log with its outcome.

### D5. Off the main thread

Every read is a process through `ShellRunner`; parsing runs in the repository, off the main actor. The store gets the finished list, keeps the row models and builds them again only when the list, the busy rows or the Force Stop offer change. The waits of D4 are an injected function, so the tests do not sleep. No timer.

### D6. Consent

`lsof` is a new executable. The owner said yes on 2026-12-05 (feature plan, F6, "Consents"). It comes with macOS at `/usr/sbin/lsof`, sends nothing, and has no version of its own to pin. It is in `Scripts/allowed-tools.txt` and `docs/DEPENDENCIES.md`.

## Step log

| Commit | What it did |
|---|---|
| `0baeac3` | F6: `ListeningPortRepository` over `lsof` and `ps`, the parsers, `ListeningPortPolicy`, `StopListeningProcessUseCase`, `ListeningPortsStore`, the Ports tool in Utils. |
