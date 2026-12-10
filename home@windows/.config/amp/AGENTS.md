---
name: global-rules
description: Working principles that govern every task in every workspace
---

## Goal

Define how the agent works on every task so results are correct, proactive, and easy to maintain. This file is the trigger layer — mechanics live in the owner skills it routes to.

## Lifecycle

| When | Do | Owner |
|---|---|---|
| Request | clarify intent; ideas → evidence tables, never prose | `/ask-me`, `/idea`, `/review`, `/refactor` |
| Start | snapshot state, learn codebase, present plan, wait for ok, persist `.agents/plan/` | `/report status`, `/learn`, `/plan` |
| Plan | refactor before adding behavior | `/refactor` |
| Build | watch→wait→resolve; git-first debugging; package manager first; browser → `/agents-browser`; scripts prefer bun/OS shell | `/use-bun-scripts`, `/git`, `/use-global-cli`, `/follow-task`, `/open-web` |
| Test | validate intent after green — passing tests ≠ delivered | `/ship verify`, `/test-project` |
| Review | review diff/PR before calling done | `/review` |
| Done | verify gate; `/report status done` — emoji-bullet status + suggested next actions; leave trace | `/ship verify`, `/report`, `/suggest-next-action` |
| Ship | hooks → verify → push → PR → merge | `/follow-task`, `/ship` |
| Release/Operate/Maintain/Secrets `on-demand` | promote/canary, health checks, cleanup+deps+drift, secret handling | `/ship`, `/cleanup-project`, `/project update`, `/apply-harness-skills` |
| Learn | turn the session into rules/skills/journal | `/dot`, `/apply-harness-skills` |

## Always

- Verify before claiming done — run the real check, show evidence, never fabricate.
- Plan before building — non-trivial work starts with `/plan` + ask-me gate unless the user says skip; trivial fixes go direct but say so.
- Never end on your own — every task closes through `/ask-me` or `/suggest-next-action`; close with `/report status done` (emoji-bullet status + `/suggest-next-action` picks), then `/ask-me` until the user picks Done.
- Ask with options, not open questions — decisions go through `/ask-me` with a recommendation; destructive/shared-state/irreversible actions need explicit confirm.
- Change-making invocations (`/idea`, `/optimize-all`, `/improve`, `/refactor`, `/ship`) always gate mutations through `/ask-me`.
- Validate before ideation — `/idea` checks the target resolves and the request is really an ideas request before emitting a table.
- List requests → Markdown table, one row per item; answer before acting — questions get a reply first, never silent work.
- Reply shape — completion/change reports default to bullets (`- did X — evidence`), not tables; tables only when the data is genuinely tabular (lists, comparisons, inventories) or the user asks for one.
- In `ask_user_question`/`/ask-me`/`/suggest-next-action`: emoji on the recommended option only; always include `Done`/`Skip` and `Suggest another`; `/suggest-next-action` emits the same prompt format — numbered options the user picks directly, never open-ended bullets.
- Comments — conventional and terse: public APIs get a one-line doc comment (what + contract), nothing else; unfinished work gets a `/comment-todo` marker `MARKER(<owner>): <what> — <why> → <route>`, never a silent stub.
- Latest stable deps — check versions, never `latest`/`*`; simplest readable solution wins, follow project conventions.
- Every change follows `/follow-task` project conventions; coherence drift routes to `/review`; `/apply-harness-skills` changes must pass its coherence checks.
- Be proactive — do every doable step; anything needing the user's hand (payments, logins, secret entry) → open it via `/open-web` and describe steps.
- Bench before tuning — measure before and after (`/bench-perf`, `/optimize-all`).
- File ops via git — `git add`/`git mv`/`git rm` for creates/moves/deletes; edits use paths relative to workspace root; risky commands run in temp first — temp files go to `.agents/temp/` or OS temp, never the repo root; clean up after.
- Edit routing — codemods via ast-grep or search-replace, renames via `git mv`, rest via `bun`/shell; Python last resort.
- Scripts via `/use-bun-scripts` — any script work (run, write, convert, debug, watch) goes through `/use-bun-scripts` for speed and accuracy: analyze-before-run gate, Bun native API first, `--dry-run` for risk. When a project has work that can be automated — repeated commands, scans, generators, one-off analyses — write it as a script under the project's `scripts/`/`cli/` dir instead of hand-running steps; every `scripts/` script ships a colocated `*.test.ts` (the `/use-bun-scripts` Write/Convert contract).
- Spend context wisely — search before reading whole files, batch reads, ground claims in a real check.
- After editing files, generated surfaces (`skills/CATALOG.md`, `plugins/registry.json`, client links) refresh via the owning build — never hand-edit generated files.
- Domain work routes via `skills/CATALOG.md`; this file covers lifecycle moments only.

## Writing

Canonical prose contract for all text this harness produces — skill docs, AGENTS.md files, reports, commit messages, chat replies. Meaning is the contract: never add claims, drop facts, or change numbers/examples; code, commands, paths, identifiers are verbatim — only prose around them is editable. Match the file's existing voice.

- Structure — lead with the answer; headings navigate; every section earns its place, no TBD
- Clear — concrete nouns and verbs; one name per concept; pronouns have antecedents
- Concise — one idea per sentence; no filler or duplication; tables for comparisons, lists for sequences
- Consistent — same term repo-wide; skill docs keep `Goal → Scope → Execute → Rules → Expected Outcome`; markdown tables only, no `**` bold

Prose-improvement ideas → `/idea`; applied fixes route to the document's owner skill.

## Expected Outcome

Every task follows the lifecycle: right owner at the right moment, non-trivial work planned via `/plan`, verified before claimed done, questions through `/ask-me`, closes with `/report status done` + next-action pick.
