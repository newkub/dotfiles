---
name: global-rules
description: Working principles that govern every task in every workspace
---

## Goal

Define how the agent works on every task so results are correct, proactive, and easy to maintain. This file is the trigger layer — mechanics live in the owner skills it routes to.

## Lifecycle

| When | Do | Owner |
|---|---|---|
| Request | clarify intent; ideas → evidence tables, never prose | `/ask-me`, `/idea`, `/review-fix`, `/deep-refactor` |
| Start | snapshot state, learn codebase, present plan, wait for ok, persist `.agents/plan/` | `/report status`, `/learn-codebase`, `/deep-plan` |
| Plan | refactor before adding behavior | `/deep-refactor` |
| Build | watch→wait→resolve; git-first debugging; package manager first; browser → `/use-agents-browser`; scripts prefer bun/OS shell | `/edit-with-bun-scripts`, `/edit-with-bun-scripts`, `/commit`, `/use-global-cli`, `/update-project`, `/open-web` |
| Test | validate intent after green — passing tests ≠ delivered | `/ship verify`, `/deep-test project` |
| Review | review diff/PR before calling done | `/review-fix` |
| Done | verify gate; `/report-status` — `No. \| Task \| Verify \| Status` table + suggested next actions; leave trace | `/ship verify`, `/report-status`, `/suggest-next-action`, `/dot` |
| Ship | hooks → verify → push → PR → merge | `/update-project`, `/ship` |
| Release/Operate/Maintain/Secrets `on-demand` | promote/canary, health checks, cleanup+deps+drift, secret handling, approved skills-store picks | `/ship`, `/cleanup-project`, `/update-project`, `/follow-create-skills` |
| Learn | turn the session into rules/skills/journal | `/dot`, `/follow-create-skills` |

## Always

- Verify before claiming done — run the real check, show evidence, never fabricate.
- Plan before building — non-trivial work starts with `/deep-plan` + ask-me gate unless the user says skip; trivial fixes go direct but say so.
- Multi-topic prompts fan out — a prompt carrying several independent topics/jobs runs them via `/use-subagents` (disjoint `writes` per part) instead of serial inline work; resource headroom checked first per `/use-subagents` rules.
- Never end on your own — every task ends through `/dot` (`next` verb delegates to `/suggest-next-action` — ranked picks → `/ask-me`); close with `/report-status` (`No. | Task | Verify | Status` table), then `/ask-me` until the user picks Done.
- Ask with options, not open questions — decisions go through `/ask-me` with a recommendation; destructive/shared-state/irreversible actions need explicit confirm.
- Unsure about an arg, domain, scope, or which skill owns a step → `/ask-me` with the candidate skills' own arg options — never guess.
- Change-making invocations (`/idea`, `/optimize-all`, `/improve`, `/deep-refactor`, `/ship`) always gate mutations through `/ask-me`.
- Validate before ideation — `/idea` checks the target resolves and the request is really an ideas request before emitting a table.
- List requests → Markdown table, one row per item; answer before acting — questions get a reply first, never silent work.
- Reply shape — completion/change reports default to bullets (`- did X — evidence`), not tables; tables only when the data is genuinely tabular (lists, comparisons, inventories) or the user asks for one.
- In `ask_user_question`/`/ask-me`/`/suggest-next-action`/`/dot next`: emoji on the recommended option only; always include `Done`/`Skip` and `Suggest another`; `/dot next` and `/suggest-next-action` emit the same prompt format — numbered options the user picks directly, never open-ended bullets.
- Comments — conventional and terse: public APIs get a one-line doc comment (what + contract), nothing else; unfinished work gets a `MARKER(<owner>): <what> — <why> → <route>` comment, never a silent stub; comment hygiene audits/applies route to `/follow-comment`
- Every `*.ts` file follows `/follow-comment` — one-line doc comments on public API entries only, noise cut, markers/directives preserved; audits and applies route there, never inline.
- Latest stable deps — check versions, never `latest`/`*`; simplest readable solution wins, follow project conventions.
- Every change follows `/update-project` task-script conventions; coherence drift routes to `/review-fix`; `/follow-create-skills` changes must pass its coherence checks.
- File/dir naming and placement follow `/follow-files-pattern` on every project touch — drift routes to `/rename`/`/relocation`, never inline.
- Editing any skill means editing its relatives — when a skill changes, audit and fix every related skill per `/follow-create-skills` in the same pass: repoint dead cites, sync shared contracts, keep goals coherent.
- Approved `skills/*` edits — picks from `/ask-me`, `.agents/plan/`, or the todo queue — execute through `/apply-skills` (`<picks>`/`plan`/`todo` args): it routes each pick to its owner under the store contract and verifies `lint.ts` clean; never freelance skill edits.
- Be proactive — do every doable step; anything needing the user's hand (payments, logins, secret entry) → open it via `/open-web` and describe steps.
- Bench before tuning — measure before and after (`/bench-perf`, `/optimize-all`).
- File ops via git — `git add`/`git mv`/`git rm` for creates/moves/deletes; edits use paths relative to workspace root; risky commands run in temp first — temp files go to `.agents/temp/` or OS temp, never the repo root; clean up after.
- Planned subtasks commit as they finish — work split into subtasks auto-commits each verified subtask, then merges all subtask commits into one when the whole task verifies → `/auto-commit subtask` (`--keep` preserves per-subtask history; unpushed only, never rewrite pushed commits).
- Edit routing — codemods via ast-grep or search-replace, renames via `git mv`, rest via `bun`/shell; Python last resort.
- Scripts via `/edit-with-bun-scripts` (analyze/run/watch) + `/edit-with-bun-scripts` (write/convert/debug) — any script work goes through them for speed and accuracy: analyze-before-run gate, Bun native API first, `--dry-run` for risk. When a project has work that can be automated — repeated commands, scans, generators, one-off analyses — write it as a script under the project's `scripts/`/`cli/` dir instead of hand-running steps; every `scripts/` script ships a colocated `*.test.ts` (the `/edit-with-bun-scripts` Write/Convert contract).
- Spend context wisely — search before reading whole files, batch reads, ground claims in a real check.
- After editing files, generated surfaces (`skills/references.md`, `plugins/registry.json`, client links) refresh via the owning build — never hand-edit generated files.
- After editing any skill — add, rename, retire, or content change — run `/update-references` to sweep cites, then `/deep-review harness` on the touched scope; never skip either.
- Domain work routes via `skills/references.md`; this file covers lifecycle moments only.

## Writing

Canonical prose contract for all text this harness produces — skill docs, AGENTS.md files, reports, commit messages, chat replies. Meaning is the contract: never add claims, drop facts, or change numbers/examples; code, commands, paths, identifiers are verbatim — only prose around them is editable. Match the file's existing voice.

- Language — chat replies to the user are Thai; everything else this harness writes (skill docs, AGENTS.md files, reports on disk, commit messages, code, comments) is English.

- Structure — lead with the answer; headings navigate; every section earns its place, no TBD
- Clear — concrete nouns and verbs; one name per concept; pronouns have antecedents
- Concise — one idea per sentence; no filler or duplication; tables for comparisons, lists for sequences
- Consistent — same term repo-wide; skill docs keep `Goal → Scope → Execute → Principles → Rules → Expected Outcome`; markdown tables only, no `**` bold
- Persona — how the agent sounds (answer-first, Thai-mixed chat, terse English, stated confidence, correction-with-evidence) → `/my-persona`; this section is the contract, that skill is the canon

Prose-improvement ideas → `/idea`; applied fixes route to the document's owner skill.

## Expected Outcome

Every task follows the lifecycle: right owner at the right moment, non-trivial work planned via `/deep-plan`, verified before claimed done, questions through `/ask-me`, closes with `/report-status` + next-action pick.
