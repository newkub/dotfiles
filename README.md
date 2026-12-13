# Dotfiles

Personal dotfiles tracked in place by [mise](https://mise.jdx.dev) `[dotfiles]`
(`mise dot` / `mise dotfiles`) — no chezmoi, no symlinks. Files stay where they
are; mise saves checkpoints into a local bare repo and syncs them to this
repository.

## Introduction

Dotfiles managed by mise's track mode: every tracked file keeps its real path on
each machine, edits are checkpointed automatically, and a secret-scanning gate
stands between local history and the GitHub origin.

Two machines share the repo — Windows (`Veerapong`, Windows 11) and WSL
(`ArchLinux`) — each declaring its own `[dotfiles]` table in
`~/.config/mise/config.toml`.

## Features

| Feature | Description | Concept | Principle |
|---|---|---|---|
| Track in place | files stay at real paths; mise snapshots them into history | checkpoint history | no symlinks, no deploy step |
| Per-OS variants | same repo path, separate content streams per OS | variant-scoped enrollment | Windows and WSL never cross |
| Secret gate | `gitleaks git` scans pending checkpoints before every push | gated sync | no leaks reach origin |
| Auto capture | history watcher checkpoints edits without manual saves | event-driven snapshots | sync stays one command |
| Synced skills | agent skills under `~/.config/agents/skills/` travel with the dotfiles | config-as-content | consistent agent setup per machine |

## How it Works

```text
edit live file (~/.bashrc, ~/.config/*, ...)
  → watcher / `mise dot save` checkpoints it into the local bare repo
  → `mise run dotfiles:sync` → gitleaks scans origin/main..HEAD
  → pass → `mise dot sync` pushes; other machine `mise dot pull` applies
```

`mode = "track"` records history only — it does not deploy or symlink files.
`config.local.toml` (machine-local origin declaration) is always omitted from
capture.

## Get Started

```bash
# prerequisites — mise >= the version that ships `mise dot`; verify with `mise --version`
mise install

# this repo is the sync target — machines pull through mise, not git clone
git clone git@github.com:newkub/dotfiles.git && cd dotfiles   # optional: browse snapshots

# per machine, once — declare tracked entries + origin (see ## Configuration)
mise dot sync            # pull incoming checkpoints from the other machine
mise bootstrap services apply   # start the history watcher
```

## Usage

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

## Secret gate

`mise run dotfiles:sync` is the only approved way to push. It runs
`gitleaks git` over `origin/main..HEAD` in the local history repo and aborts
before `mise dot sync` when it finds a leak. Bare `mise dot sync`/`push` skips
the gate — do not use them.

Never track secrets (`*.env`, `auth.json`, `credentials*`, `secrets.json`,
`hosts.yml` with tokens, `.git-credentials`, `*.pem`, `*.key`) — use `exclude`
or keep them untracked. The audit procedure lives in the synced
[check-config](home@windows/.config/agents/skills/check-config/SKILL.md) skill.

## Configuration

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

## For Agents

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

### CLI — `mise dot`

| Item | Description | Option | Default |
|---|---|---|---|
| `status` (`ls`) | state of tracked files and sync | `--local` | — |
| `save` | checkpoint tracked files now | — | — |
| `sync` | push checkpoints + fetch incoming | — | — |
| `pull` | write fetched changes to tracked files | — | — |
| `conflicts` | compare both sides of a sync conflict | — | — |
| `history` | browse saved versions | — | — |
| `rollback [PATH]…` | return files to a checkpoint's version | `--to <REF>` | most recent differing version |
| `track <path>` | track a file/dir in place | `--os`/`--profile`/`--machine`/`--dry-run` | same content all machines |
| `origin` | show/connect/disconnect the origin repo | — | — |
| `paths` / `files` | list tracked paths / directory tracking state | — | — |

Deploy-mode subcommands (`add`, `apply`, `diff`, `unapply`, `edit`, `capture`,
`exclude`, `include`, `recover`, `undo`, `notify`) exist but this repo uses
`mode = "track"` only.

## Resources

- <https://mise.jdx.dev/dotfiles.html> — `[dotfiles]` entry modes and variants
- <https://mise.jdx.dev/dotfiles/history.html> — checkpoint history and sync
- [AGENTS.md](AGENTS.md) — repo working agreements
- [mise.toml](mise.toml) — repo-local task definitions (`sync`/`status`/`export`/`restore`)

## Development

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

Private — all rights reserved.
