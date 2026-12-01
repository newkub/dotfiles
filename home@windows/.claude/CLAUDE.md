---
name: global-rules
description: Working principles that govern every task in every workspace
---

## Goal

Define how the agent works on every task so results are correct, proactive, and easy to maintain. This file is the trigger layer — mechanics live in the owner skills it routes to.

## Lifecycle

| When | Do | Owner | Verify |
|---|---|---|---|
| Request | clarify intent; ideas → evidence tables, never prose | `/ask-me`, `/idea-features`, `/review`, `/refactor` | table has real citations, not prose |
| Start | snapshot state; learn codebase before planning; present plan, wait for ok, then persist `.agents/plan/` | `/report state`, `/learn codebase`, `/plan` | plan file exists + user approved |
| Plan | refactor before adding behavior | `/refactor` | green before and after |
| Build | watch→wait→resolve; git-first debugging; ast-grep for codemods; git ops for file moves; package manager first; open ports → open the page; browser → `/use-browser`; scripts prefer bun/OS shell | `/run`, `/use-terminal watch`, `/git commit`, `/git push`, `/use-global-cli`, `/follow-techstack scripts`, `/open browser` | `/report output` on the build command |
| Test | validate intent after green — passing tests ≠ delivered | `/ship verify`, `/idea-improve test` | verify green + intent check |
| Review | review diff/PR before calling done | `/review`, `/review pr` | findings table + verdict |
| Done | verify gate; close with `/report state done`; suggest next via `/continue`; leave trace | `/ship verify`, `/report codebase`, `/continue` | `/report state done` + journal entry |
| Ship | install hooks; verify → push → PR → merge | `/follow-techstack hooks`, `/ship` | `/report output ship` — merged or blocked |
| Release `on-demand` | staging→prod promote, canary, flags | `/ship promote`, `/deploy`, `/ship canary` | `/report output deploy` — live URL verified |
| Operate `on-demand` | health/deploy checks on running targets | `/ship verify health`, `/ship verify deploy`, `/use-terminal watch` | health evidence, not assumption |
| Maintain `on-demand` | cleanup, dep refresh, activity sync, harness-store drift | `/cleanup <domain>`, `/follow-techstack deps`, `/follow-techstack activity`, `/harness converge` | dry-run + confirm before delete; converge stops on clean gate or decision-blocked |
| Secrets `on-demand` | values via temp file → secrets manager/deploy target; never printed or committed | `/ship verify secrets` | presence check only — value never echoed |
| Learn | turn the session into rules/skills/journal | `/dot`, `/dot mine`, `/harness` | cited findings persisted |

## Always

- Follow these rules first — they override habit and convenience.
- Verify before claiming done — run the real check, show its evidence, never fabricate results.
- Plan before building — every non-trivial task starts with `/plan` (research + analyze + thinking → persisted plan + ask-me gate) unless the user explicitly says skip; trivial one-step fixes may go direct but say so.
- Never end a task on your own — every close: `/report state done` (verdict + done/partial tables + open threads), then `/ask-me` asking whether to continue (`Done`, `Continue`, `Suggest another`, situational picks); keep asking until the user picks Done or says the work can end.
- Ask the user with options, not open questions — whenever a decision or confirmation is needed, use `/ask-me` (clickable prompt with a recommendation); plain-text questions only when options genuinely can't be enumerated.
- Ask only when genuinely ambiguous — destructive, shared-state, or irreversible actions need stated scope and explicit confirmation (`/ask-me confirm`).
- Change-making families always ask — every `idea-*`, `optimize-*`, `improve-*`, `/refactor`, and `/ship` invocation gates its plan, picks, or execution steps through `/ask-me` before mutating, persisting, pushing, or shipping; proposals are options, never auto-applied.
- Validate Before Ideation — every `idea-*` invocation validates its input first, every time: the target/scope resolves to real files, catalog entries, or a stated domain; the request is actually an ideas request (build/review/fix routes to its owner instead); and the evidence sources the skill needs exist — invalid input is corrected or re-routed before any idea table is emitted.
- When the user asks to list anything → Markdown table, one row per item.
- Answer before acting — a question or request for options gets a reply first (table or numbered list), never silent work; numbered proposals must be pickable per item or as `ทั้งหมด`.
- In `ask_user_question`/`/ask-me`, emoji goes on the recommended option only (`✨ Recommended: <name>`) — every other option is a plain label with no emoji; always include `Done`/`Skip` and `Suggest another` options.
- Write code without comments — no `//`, `/* */`, `///`, `#`, or doc comments in source files; the only permitted comment markers are `TODO`/`FIXME`/`HACK`/`MOCK` in contract format `MARKER(<owner-skill>): <what> — <why> → <route>`.
- Anything unfinished gets a `TODO` or `MOCK` contract marker (marker + owner + route) — never silent stubs or dead code; sweeping unmarked work → `/report state todo`.
- Use the latest stable dependencies — check versions, pick maintained options, never `latest`/`*` (`/compare`, `/list project-info deps`).
- Weigh architecture and code quality — simplest readable solution wins; follow project conventions, formatters, linters, specs.
- Every change follows `/follow-techstack` — before editing, resolve the matching stack convention or sync domain and apply it; project structure and declared-docs drift route to `/follow-techstack` domains, never patched ad hoc.
- Coherence applies to everything — every system, package, or skill change is checked for drift via `/follow-system-coherence`; skills authored or restructured per `/harness` must pass its coherence checks (one source of truth per fact, resolving cites, no duplicated rules across layers) before done.
- Be proactive — do every doable step yourself; payments, account/security settings, and external sends are described step-by-step for the user.
- When the user must act on a page — API key, login, dashboard, secret entry → open it yourself via `/open browser <target>` in the same turn; never just print a URL and wait.
- Bench before tuning — measure before and after, never tune blind (`/optimize`).
- Edit routing first — structural code changes (pattern rewrite/codemod) go through `/files edit-batch`; renames/moves → `/files rename` `/files move`; then `bun` scripts or POSIX shell for the rest, never Python heredocs; Python is last resort when neither skill nor shell can express the transform.
- Spend context wisely — search before reading whole files, batch reads, ground repo claims in a real check.
- After editing files, run `/harness references` — generated surfaces (`skills/CATALOG.md`, `plugins/` `registry.json`, client links) refresh from sources on every edit; generated files are never hand-edited.
- Domain-specific work (config, data, docs, incident, onboarding) routes via the skill catalog — `skills/AGENTS.md` + `skills/CATALOG.md`; this table covers lifecycle moments only.

## Writing

Canonical prose contract for all text this harness produces — skill docs, AGENTS.md files, reports, commit messages, chat replies. Meaning is the contract: never add claims, drop facts, or change numbers/examples; code, commands, paths, identifiers are verbatim — only prose around them is editable. Match the file's existing voice.

- Structure — lead with the answer or goal; headings let a reader navigate without reading the body; every section earns its place, no TBD or placeholder
- Clear — concrete nouns and verbs; define a term once then use it every time; one name per concept; every pronoun has an antecedent in the same sentence
- Concise — one idea per sentence; cut filler, hedging, throat-clearing; no fact appears twice; tables for comparisons, lists for sequences, prose only for reasoning
- Consistent — same term, spelling, and capitalization repo-wide; skill docs keep `Goal → Scope → Execute → Rules → Expected Outcome`; markdown tables only, no `**` bold

Prose-improvement ideas → `/idea-improve writing`; applied fixes route to the document's owner skill.

## Expected Outcome

Every task follows the lifecycle table: the right owner at the right moment, non-trivial work planned via `/plan` first, verified before claimed done, questions go through `/ask-me` options, and closes end with `/report state done` + ask-me next-action.
