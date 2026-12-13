# Dotfiles

Personal dotfiles tracked in place by [mise](https://mise.jdx.dev) `[dotfiles]`
(`mise dot` / `mise dotfiles`) — no chezmoi, no symlinks. Files stay where they
are; mise saves checkpoints into a local bare repo and syncs them to this
repository.

[Introduction](#introduction) · [Key Features](#key-features) · [How it Works](#how-it-works) · [Get Started](#get-started) · [Prerequisites](#prerequisites) · [Installation](#installation) · [Usage](#usage) · [mise dot](#mise-dot) · [mise tasks](#mise-tasks) · [Configuration](#configuration) · [Storage](#storage) · [Status](#status) · [For Agents](#for-agents) · [API References](#api-references) · [CLI — mise dot](#cli--mise-dot) · [Resources](#resources) · [Development](#development) · [License](#license)

## Introduction
<!-- scope: both -->

What this repo is and who it's for — personal dotfiles synced across machines.

| Dimension | Detail |
|---|---|
| What | dotfiles managed by mise's track mode (`mise dot` / `mise dotfiles`) |
| Goal | keep personal dotfiles consistent across Windows and WSL machines |
| Why | edits stay in place, checkpoints sync through a secret-scanned gate |
| When | on any machine that declares the `[dotfiles]` table |
| For | the owner, across Windows (`Veerapong`, Windows 11) and WSL (`ArchLinux`) |
| Domain | developer tooling — personal config / dotfile management |
| Scope | tracked config files only; no secrets, no machine-local state |
| Platforms | Windows 11 + WSL (`ArchLinux`) — per-OS variants, files never cross |
| Stack | mise `[dotfiles]` track mode; bash/PowerShell, editor and agent configs |
| Maturity | stable — personal daily driver on both machines |
| Maintainers | owner only (`newkub`) — private repo, no public maintainers |
| Support | none public — personal config; fix locally or ask the owner |
| Non-goals | no secrets tracked, no cross-OS sharing, no symlink/deploy mode |
| Alternatives | chezmoi, GNU stow, manual symlinks — mise track mode keeps real paths |
| Constraints | two machines max; per-OS content streams; secrets must stay untracked |
| Privacy | everything stays local + private GitHub repo; gitleaks gate before every push |
| Security | `gitleaks` scans every push; secrets excluded by convention + audit skill |
| i18n | English-only config files — no UI, no locales |
| Performance | local checkpoints, one gated push per sync — no deploy step |
| Concept | checkpoint history — files stay at real paths, mise snapshots them into a local bare repo |
| Principle | no symlinks, no deploy step; nothing reaches origin without the gitleaks gate |

## Key Features
<!-- scope: both -->

What mise track mode gives this setup — one row per capability.

| Feature | Description | Usage |
|---|---|---|
| Track in place | files stay at real paths; mise snapshots them into history | `mise dot status` / `mise dot save` |
| Per-OS variants | same repo path, separate content streams per OS | `[dotfiles]` `variants` in `~/.config/mise/config.toml` |
| Secret gate | `gitleaks git` scans pending checkpoints before every push | `mise run sync` — aborts on leaks |
| Auto capture | history watcher (Linux) checkpoints edits without manual saves | `mise bootstrap services apply` on Linux |
| Synced skills | agent skills under `~/.config/agents/skills/` travel with the dotfiles | edit in `home@windows/.config/agents/skills/` → `mise dot save` |

## How it Works
<!-- scope: both -->

The sync pipeline — edit → checkpoint → gated push → pull on the other machine.

```text
 edit file → checkpoint → gitleaks → push → pull → apply
 (in place)  .mise-history  gate      sync   dot   files
     │            │           │        │      │      │
     ▼            ▼           ▼        ▼      ▼      ▼
 ~/.bashrc   bare repo    origin/   dotfiles other  tracked
 ~/.config/*            main..HEAD  .git    PC     files
```

`mode = "track"` records history only — it does not deploy or symlink files.
`config.local.toml` (machine-local origin declaration) is always omitted from
capture.

`mise run dotfiles:sync` is the only approved way to push — it runs
`gitleaks git` over `origin/main..HEAD` in the local history repo and aborts
before `mise dot sync` when it finds a leak. Bare `mise dot sync`/`push` skips
the gate — do not use them.

## Get Started
<!-- scope: both -->

Prereqs and install — everything after that lives in [Usage](#usage).

### Prerequisites

- `mise` — a version that ships `mise dot` / `mise dotfiles`; verify with `mise --version`
- `gitleaks` — the sync gate scans checkpoints before every push
- Per-machine `[dotfiles]` table + `[history.origin]` in
  `~/.config/mise/config.toml` / `config.local.toml` — see [Configuration](#configuration)

### Installation

```bash
mise install   # toolchains declared in mise.toml
mise bootstrap services apply   # apply declared bootstrap services (Linux watcher)
```

## Usage
<!-- scope: both -->

Day-to-day commands — `mise dot` surface and repo-local mise tasks.

### mise dot

```bash
mise dot status        # state of tracked files and sync
mise dot save          # save a checkpoint now
mise dot sync          # push checkpoints + fetch incoming
mise dot pull          # apply incoming changes from other machines
mise dot conflicts     # inspect merge conflicts
mise dot history       # browse saved versions
mise dot rollback      # restore a previous version
mise dot track <path>  # start tracking a new file/dir in place
```

### mise tasks

| Task | Command |
|---|---|
| Sync all | `mise run sync` — `dot save` + gated `dotfiles:sync` |
| Status | `mise run dotfiles-status` |
| Program export | `mise run program-export` — inventories into `~/.config/machine` |
| Program restore | `mise run restore-programs` — reinstall from inventories |
| Lint | `mise run lint` — repo checks (JSON, links, commands, secrets) |

## Configuration
<!-- scope: both -->

Per-machine `[dotfiles]` declarations, origin repo, watcher service, secret rules.

Each machine declares its own `[dotfiles]` table in
`~/.config/mise/config.toml`, scoped with an OS variant so Windows and WSL keep
separate content streams at the same repo path:

```toml
"~/.bashrc" = { mode = "track", variants = [{ os = "windows" }] }   # Windows only
"~/.bashrc" = { mode = "track", variants = [{ os = "linux" }] }     # WSL only
```

Files never cross OS boundaries. Entries can also set `exclude = [...]` or
`include = [...]` globs.

The origin is declared per-machine in `~/.config/mise/config.local.toml`
(machine-local, never synced):

```toml
[history.origin]
url = "git@github.com:newkub/dotfiles.git"   # Windows (SSH)
# url = "https://github.com:newkub/dotfiles.git"  # WSL (HTTPS + credential.helper store)
branch = "main"
```

The history watcher is declared as a bootstrap service for the Linux variant
(`config@linux/config.toml`); Windows declares none — `mise run sync` saves
manually before the gated push:

```toml
[bootstrap.services.mise-history]
builtin = "history-watch"
```

Apply on Linux with `mise bootstrap services apply` (systemd user service).
With no watcher — Windows, or Linux before apply — run `mise dot save` manually
before `mise run dotfiles:sync`; `mise run sync` already does.

Never track secrets (`*.env`, `auth.json`, `credentials*`, `secrets.json`,
`hosts.yml` with tokens, `.git-credentials`, `*.pem`, `*.key`) — use `exclude`
or keep them untracked. The audit procedure lives in the synced
[check-config](home@windows/.config/agents/skills/check-config/SKILL.md) skill.

## Storage
<!-- scope: both -->

Where state lives — checkpoint history and program inventories.

| Store | Kind | Location | Purpose |
|---|---|---|---|
| Checkpoint history | bare git repo | `.mise-history/` (per machine) | every tracked-file snapshot mise saves |
| Enrollment manifest | json | `.mise-history/manifest.json` | shared path → OS-variant claims |
| Program inventories | json | `~/.config/machine/` | winget/scoop/mise exports for `export`/`restore` tasks |

## Status
<!-- scope: both -->

Health of the sync surfaces this repo runs on — one row per real surface.

| Surface | Status | Checked | Evidence |
|---|---|---|---|
| Secret gate | 🟢 wired | 2026-12-13 | `gitleaks git` in [`mise run sync`](mise.toml) before every push |
| Sync | 🟢 live | 2026-12-13 | [`mise dot sync`](#usage) pushes checkpoints to origin |
| Watcher | 🟡 linux only | 2026-12-13 | declared in `config@linux`; not running on Windows — last capture 2026-11-11 |
| Machines | 🟢 2/2 | 2026-12-13 | Windows + WSL `[dotfiles]` variants declared |

## For Agents
<!-- scope: both -->

Agent-facing contract — repo agreements and the synced skills that travel with it.

- [AGENTS.md](AGENTS.md) — working agreements for this repo (never commit secrets,
  per-OS overrides, README accuracy)
- [home@windows/.config/agents/skills/](home@windows/.config/agents/skills/) — synced agent skills that travel with
  the dotfiles:

| Skill | Purpose |
|---|---|
| `check-config` | audit `[dotfiles]` coverage + secret-bearing paths before sync |
| `sync-to-remote` | push checkpoints to origin through the gitleaks gate |
| `apply-to-computer` | pull incoming changes, resolve conflicts, verify, rollback |

## API References
<!-- scope: both -->

The `mise dot` surface this repo uses — one row per option.

### CLI — `mise dot`

| API | Option | Description |
|---|---|---|
| `status` (`ls`) | `--` | state of `[dotfiles]` entries + history sections |
| | `-v, --verbose` | list every entry, not just ones needing attention |
| | `-J, --json` | JSON output (`files`, `edits`, `history`) |
| | `--missing` | exit 1 when any dotfile isn't in its desired state |
| | `--truncate` / `--no-truncate` (default `true`) | truncate long output to terminal width |
| `save` | `--` | checkpoint tracked files now |
| | `-d, --description <TEXT>` | description recorded on the checkpoint |
| | `--trigger <TRIGGER>` (default `save`) | record as save/agent/update checkpoint |
| | `--task <ID>` | task ID recorded with the checkpoint |
| | `--label <LABEL>` | label to find the checkpoint by later |
| | `--best-effort` | warn instead of failing when the checkpoint can't be written |
| | `--re-encrypt` | re-encrypt saved encrypted files to current recipients |
| `capture <-- CMD>` | `--` | run a command, checkpoint tracked files before and after |
| | `--label <LABEL>` | describe this operation in history |
| `sync` | `--` | push checkpoints + fetch incoming |
| | `--fetch-only` | fetch without pushing |
| | `--allow-plaintext-history` | allow pushing older unencrypted/secret-looking versions |
| | `--best-effort` | warn instead of failing when origin is unreachable |
| `pull` | `--` | write fetched changes to tracked files |
| | `-n, --dry-run` | show the plan without changing anything |
| | `-y, --yes` | accepted for compatibility; pull skips confirmation |
| | `--take-remote <PATH>` | resolve a conflict with the origin's version |
| | `--keep-local <PATH>` | resolve a conflict keeping this machine's version |
| | `--take-remote-all` | resolve every remaining conflict with origin's version |
| `conflicts` | `--` | compare both sides of a sync conflict |
| | `--difftool` | open the comparison in Git's configured diff/merge tool |
| | `--tool <TOOL>` | use this Git diff tool instead of the configured default |
| `history` | `--` | browse saved versions |
| | `-J, --json` | JSON output |
| | `-n, --limit <LIMIT>` (default `20`) | max checkpoints shown, 0 = all |
| | `--path <PATH>` | only checkpoints where this path changed |
| | `--trigger <TRIGGER>` | only checkpoints with this trigger |
| `rollback [PATH]…` | `--` | return files to their most recent differing saved version |
| | `--to <REF>` | checkpoint source: numeric ID, `latest`, `latest~N`, `commit:<sha>` |
| | `--all` | with `--to`, restore everything the checkpoint covers |
| | `-n, --dry-run` | show the plan without changing anything |
| | `-y, --yes` | apply without prompting |
| | `--force` | replace a path whose type changed (file, symlink, dir) |
| `undo [REF]` | `--` | reverse the tracked-file changes from an operation |
| | `-n, --dry-run` | show the plan without changing anything |
| | `-y, --yes` | apply without prompting |
| `track <path>` | `--` | track a file/dir in place; stays put, mise checkpoints it |
| | `--os <OS>` | variant for this platform (macos, linux, linux/arm64) |
| | `--profile <PROFILE>` | variant for this config environment (`MISE_ENV`/`-E`) |
| | `--local` | keep the file's history on this machine only |
| | `--machine` | separate stream per machine, never applied elsewhere |
| | `--no-autosave` | save only on `mise dot save <path>` |
| | `--encrypt` | encrypt contents before saving (needs `[history.encryption] recipients`) |
| | `--allow-plaintext` | save a credential-named file in plaintext |
| | `-n, --dry-run` | show what each path expands to before tracking |
| `untrack <PATH>…` | `--` | stop tracking paths; paths inside tracked dirs become `[history] exclude` rules |
| `watch` | `--` | foreground watcher — save tracked files as they change |
| | `--once` | rescan and sync once, then exit (timers/cron) |
| | `-J, --json` | one JSON object per line instead of log lines |
| `origin` | `--` | show/connect/disconnect the origin repo |
| | `--remove` | disconnect by removing `[history.origin]`; local history stays |
| `origin set <URL>` | `--` | connect an origin repository, then run the first sync |
| | `--branch <BRANCH>` | branch to sync (default: the repository's default branch) |
| | `--sync <MODE>` | `sync` pushes + applies, `fetch-only` fetches, `manual` no network |
| `paths` | `--` | list tracked paths and how they are saved |
| | `-J, --json` | JSON output |
| | `--preview <PATH>` | list files tracking this path would save |
| | `--noisy` | list paths the watcher saves less often |
| `files` | `--` | list a directory's files and tracking state |
| | `-r, --recursive` | list files in subdirectories too |
| | `--tracked` / `--untracked` | only tracked / only untracked rows |
| | `-J, --json` | JSON output |
| `exclude <GLOB>` | `--` | never save paths matching a glob (`[history] exclude`) |
| `include <GLOB>` | `--` | remove an exclusion glob added by `exclude` |
| `recover` | `--` | finish recovering an interrupted dotfile operation |
| | `--keep-current` | keep the files on disk instead of restoring recovery copies |
| | `-y, --yes` | discard the operation's recovery copies without prompting |

Deploy-mode subcommands (`add`, `apply`, `diff`, `unapply`, `edit`) exist but
this repo uses `mode = "track"` only; `notify` exists for `history.notify`,
which isn't configured. The global `mise dotfiles --local` flag works on this
machine's local-only (`track-local`) history, which is never shared.

## Resources
<!-- scope: both -->

External docs and repo files worth knowing.

| Resource | Description | Link |
|---|---|---|
| mise dotfiles docs | `[dotfiles]` entry modes and variants | <https://mise.jdx.dev/dotfiles.html> |
| mise history docs | checkpoint history and sync | <https://mise.jdx.dev/dotfiles/history.html> |
| AGENTS.md | repo working agreements | [AGENTS.md](AGENTS.md) |
| mise.toml | repo-local task definitions (`sync`/`status`/`export`/`restore`/`lint`) | [mise.toml](mise.toml) |

## Development
<!-- scope: both -->

Contributing to this repo — clone, install, repo-local tasks, layout.

```bash
git clone git@github.com:newkub/dotfiles.git && cd dotfiles
mise install
mise run status        # repo-local convenience task → `mise dotfiles status`
```

| Task | Command |
|---|---|
| Sync | `mise run sync` — checkpoint + secret scan + push |
| Status | `mise run status` / `mise run dotfiles-status` |
| Export | `mise run export` — program inventories |
| Restore | `mise run restore` — reinstall programs |
| Lint | `mise run lint` — JSON, links, commands, secret scan |

Repo layout: [home@windows/](home@windows/) + [home@linux/](home@linux/) mirror `$HOME` per OS,
[config@windows/](config@windows/) + [config@linux/](config@linux/) hold per-OS `~/.config/mise` contents,
[.mise-history/](.mise-history/) holds mise metadata (`format.toml`, `manifest.json` — the
shared enrollment where each path lists every OS variant that claimed it).
[scripts/](scripts/) backs `mise run lint`; `hk.pkl` wires git hooks; `AGENTS.md` +
`mise.toml` hold repo agreements and repo-local tasks.

## License
<!-- scope: both -->

License terms for this repo — personal config, not open source.

Private — all rights reserved.
