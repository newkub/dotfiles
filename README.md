# Dotfiles

Personal dotfiles tracked in place by [mise](https://mise.jdx.dev) `[dotfiles]`
(`mise dot` / `mise dotfiles`) — no chezmoi, no symlinks. Files stay where they
are; mise saves checkpoints into a local bare repo and syncs them to this
repository.

[Usage](#usage) · [Configuration](#configuration) · [API References](#api-references) · [Development](#development)

## Contents

- [Introduction](#introduction) · [Features](#features) · [How it Works](#how-it-works) · [Get Started](#get-started) · [Usage](#usage) · [Configuration](#configuration) · [For Agents](#for-agents) · [API References](#api-references) · [Resources](#resources) · [Development](#development) · [License](#license)

## Introduction

What this repo is and who it's for — personal dotfiles synced across machines.

Dotfiles managed by mise's track mode: every tracked file keeps its real path on
each machine, edits are checkpointed automatically, and a secret-scanning gate
stands between local history and the GitHub origin.

Two machines share the repo — Windows (`Veerapong`, Windows 11) and WSL
(`ArchLinux`) — each declaring its own `[dotfiles]` table in
`~/.config/mise/config.toml`.

## Features

What mise track mode gives this setup — one row per capability.

| Feature | Description | Concept | Principle |
|---|---|---|---|
| Track in place | files stay at real paths; mise snapshots them into history | checkpoint history | no symlinks, no deploy step |
| Per-OS variants | same repo path, separate content streams per OS | variant-scoped enrollment | Windows and WSL never cross |
| Secret gate | `gitleaks git` scans pending checkpoints before every push | gated sync | no leaks reach origin |
| Auto capture | history watcher checkpoints edits without manual saves | event-driven snapshots | sync stays one command |
| Synced skills | agent skills under `~/.config/agents/skills/` travel with the dotfiles | config-as-content | consistent agent setup per machine |

## How it Works

The sync pipeline — edit → checkpoint → gated push → pull on the other machine.

```text
 edit live file (~/.bashrc, ~/.config/*, ...)
        │
        ▼
 ┌──────────────────┐   checkpoint   ┌────────────────────┐
 │ tracked file     │ ─────────────▶ │ local bare repo    │
 │ real path,       │ watcher /      │ .mise-history/     │
 │ never moved      │ `dot save`     │                    │
 └──────────────────┘                └─────────┬──────────┘
                                               │
                                   mise run dotfiles:sync
                                               │
                                               ▼
                                        ┌─────────────┐
                                        │  gitleaks    │  scan origin/main..HEAD
                                        └──────┬──────┘
                            leak → abort       │ pass
                                               ▼
                                        ┌─────────────┐   push   ┌─────────────────┐
                                        │ mise dot    │ ──────▶ │ github.com/     │
                                        │ sync        │         │ newkub/dotfiles │
                                        └─────────────┘         └────────┬────────┘
                                                                         │ fetch
                                                                         ▼
                                                          other machine:
                                                          `mise dot pull`
                                                          → tracked files
```

`mode = "track"` records history only — it does not deploy or symlink files.
`config.local.toml` (machine-local origin declaration) is always omitted from
capture.

`mise run dotfiles:sync` is the only approved way to push — it runs
`gitleaks git` over `origin/main..HEAD` in the local history repo and aborts
before `mise dot sync` when it finds a leak. Bare `mise dot sync`/`push` skips
the gate — do not use them.

## Get Started

Prereqs, install, and the first commands that prove sync works.

```bash
# prerequisites — mise >= the version that ships `mise dot`; verify with `mise --version`
mise install

# this repo is the sync target — machines pull through mise, not git clone
git clone git@github.com:newkub/dotfiles.git && cd dotfiles   # optional: browse snapshots

# per machine, once — declare tracked entries + origin (see [Configuration](#configuration))
mise dot sync            # pull incoming checkpoints from the other machine
mise bootstrap services apply   # start the history watcher
```

## Usage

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

## Configuration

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

The history watcher runs as a bootstrap service on both machines:

```toml
[bootstrap.services.mise-history]
builtin = "history-watch"
```

Apply once per machine with `mise bootstrap services apply` (Windows scheduled
task / Linux systemd user service). If the watcher is disabled, run
`mise dot save` manually before `mise run dotfiles:sync` or `mise run sync`.

Never track secrets (`*.env`, `auth.json`, `credentials*`, `secrets.json`,
`hosts.yml` with tokens, `.git-credentials`, `*.pem`, `*.key`) — use `exclude`
or keep them untracked. The audit procedure lives in the synced
[check-config](home@windows/.config/agents/skills/check-config/SKILL.md) skill.

## For Agents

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

Every `mise dot` subcommand and flag — one row per option.

### CLI — `mise dot`

| API | Option | Description |
|---|---|---|
| `status` (`ls`) | `status` | state of `[dotfiles]` entries + history sections |
| | `-v, --verbose` | list every entry, not just ones needing attention |
| | `-J, --json` | JSON output (`files`, `edits`, `history`) |
| | `--missing` | exit 1 when any dotfile isn't in its desired state |
| | `--truncate` / `--no-truncate` (default `true`) | truncate long output to terminal width |
| `save` | `save` | checkpoint tracked files now |
| | `-d, --description <TEXT>` | description recorded on the checkpoint |
| | `--trigger <TRIGGER>` (default `save`) | record as save/agent/update checkpoint |
| | `--task <ID>` | task ID recorded with the checkpoint |
| | `--label <LABEL>` | label to find the checkpoint by later |
| | `--best-effort` | warn instead of failing when the checkpoint can't be written |
| | `--re-encrypt` | re-encrypt saved encrypted files to current recipients |
| `sync` | `sync` | push checkpoints + fetch incoming |
| | `--fetch-only` | fetch without pushing |
| | `--allow-plaintext-history` | allow pushing older unencrypted/secret-looking versions |
| | `--best-effort` | warn instead of failing when origin is unreachable |
| `pull` | `pull` | write fetched changes to tracked files |
| | `-n, --dry-run` | show the plan without changing anything |
| | `-y, --yes` | accepted for compatibility; pull skips confirmation |
| | `--take-remote <PATH>` | resolve a conflict with the origin's version |
| | `--keep-local <PATH>` | resolve a conflict keeping this machine's version |
| | `--take-remote-all` | resolve every remaining conflict with origin's version |
| `conflicts` | `conflicts` | compare both sides of a sync conflict |
| | `--difftool` | open the comparison in Git's configured diff/merge tool |
| | `--tool <TOOL>` | use this Git diff tool instead of the configured default |
| `history` | `history` | browse saved versions |
| | `-J, --json` | JSON output |
| | `-n, --limit <LIMIT>` (default `20`) | max checkpoints shown, 0 = all |
| | `--path <PATH>` | only checkpoints where this path changed |
| | `--trigger <TRIGGER>` | only checkpoints with this trigger |
| `rollback` | `rollback [PATH]…` | return files to their most recent differing saved version |
| | `--to <REF>` | checkpoint source: numeric ID, `latest`, `latest~N`, `commit:<sha>` |
| | `--all` | with `--to`, restore everything the checkpoint covers |
| | `-n, --dry-run` | show the plan without changing anything |
| | `-y, --yes` | apply without prompting |
| | `--force` | replace a path whose type changed (file, symlink, dir) |
| `track` | `track <path>` | track a file/dir in place; stays put, mise checkpoints it |
| | `--os <OS>` | variant for this platform (macos, linux, linux/arm64) |
| | `--profile <PROFILE>` | variant for this config environment (`MISE_ENV`/`-E`) |
| | `--local` | keep the file's history on this machine only |
| | `--machine` | separate stream per machine, never applied elsewhere |
| | `--no-autosave` | save only on `mise dot save <path>` |
| | `--encrypt` | encrypt contents before saving (needs `[history.encryption] recipients`) |
| | `--allow-plaintext` | save a credential-named file in plaintext |
| | `-n, --dry-run` | show what each path expands to before tracking |
| `origin` | `origin` | show/connect/disconnect the origin repo |
| | `--remove` | disconnect by removing `[history.origin]`; local history stays |
| `paths` | `paths` | list tracked paths and how they are saved |
| | `-J, --json` | JSON output |
| | `--preview <PATH>` | list files tracking this path would save |
| | `--noisy` | list paths the watcher saves less often |
| `files` | `files` | list a directory's files and tracking state |
| | `-r, --recursive` | list files in subdirectories too |
| | `--tracked` / `--untracked` | only tracked / only untracked rows |
| | `-J, --json` | JSON output |

Deploy-mode subcommands (`add`, `apply`, `diff`, `unapply`, `edit`, `capture`,
`exclude`, `include`, `recover`, `undo`, `notify`) exist but this repo uses
`mode = "track"` only. The global `mise dotfiles --local` flag works on this
machine's local-only (`track-local`) history, which is never shared.

## Resources

External docs and repo files worth knowing.

- <https://mise.jdx.dev/dotfiles.html> — `[dotfiles]` entry modes and variants
- <https://mise.jdx.dev/dotfiles/history.html> — checkpoint history and sync
- [AGENTS.md](AGENTS.md) — repo working agreements
- [mise.toml](mise.toml) — repo-local task definitions (`sync`/`status`/`export`/`restore`)

## Development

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

Repo layout: [home@windows/](home@windows/) + [home@linux/](home@linux/) mirror `$HOME` per OS,
[config@windows/](config@windows/) + [config@linux/](config@linux/) hold per-OS `~/.config/mise` contents,
[.mise-history/](.mise-history/) holds mise metadata (`format.toml`, `manifest.json` — the
shared enrollment where each path lists every OS variant that claimed it).

## License

All rights reserved — personal config, not open source.

Private — all rights reserved.
