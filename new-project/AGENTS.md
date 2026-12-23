# AGENTS.md

Shared guidance for coding agents and automated PR reviewers working on <project>. It applies to the whole repository. Agent-specific files such as CLAUDE.md point here instead of keeping their own rules. Each agent's personal rules (`~/.claude/CLAUDE.md` and its copies) load on top of this file; automated PR reviewers see only this file, so every rule a review should hold to is written here.

## Commands and checks

<!-- Fill in: install, serve, build, lint, unit tests, UI/browser tests. Say which checks run before a push and which only in CI. -->

## Repository map

<!-- Fill in: one line per app, library or service, and what it is for. -->

## Architecture map

<!-- Fill in: the link to the project's Unpaged architecture canvas, and one line on what the system does. In a public repository use the canvas's edit link only, never a view or join link. -->

## Read before changing

<!-- Fill in as decisions land: an area, then the decision record or doc to read before changing it. -->

## Architecture rules

<!-- Fill in: the boundaries that must never be crossed: dependency direction, where state changes happen, what stays on the server, what never reaches logs. -->

## Working agreement

- Verify facts from the current checkout before asserting them. If a check errors or returns nothing, say so instead of reporting success. Call out skipped checks, risks and assumptions; never present unverified behaviour as complete.
- Before editing, read the relevant code, tests, docs and `git status`. Keep changes that are not yours.
- The owner makes the design calls: which parts exist, what each does, how data moves, where state lives, how it fails, and anything costly to undo. Agree a change to any of these before building it, and stop when the code contradicts what was agreed.
- Make the smallest change that does what was asked: no unrelated refactors, premature abstractions, broad reformatting or speculative error handling.
- Follow all five SOLID principles from design through review: keep domain rules, orchestration, I/O and UI separate; extend through clear seams without speculative abstractions; keep fakes contract-identical to production adapters; keep interfaces narrow; and depend on abstractions at module boundaries.
- For a bug, find the root cause and add a focused reproduction test when practical. No speculative fixes.
- Behaviour changes come with focused tests, updated documentation and an ADR for architectural or product decisions in the same PR. The ADR says why, which options were turned down, and any objection raised.
- UI and browser tests wait for observable conditions, never fixed sleeps.
- Use the repository's pinned dependencies; install or update only when the task needs it.
- No destructive, deployment or publishing actions without clear authorization.

## Git and PRs

- Never commit to `main`; work on a branch.
- Conventional Commit subjects such as `feat(scope): ...`, `fix(scope): ...` or `docs: ...`.
- Never include AI attribution in commits, PRs, comments or code.
- A feature is built in slices of one idea each: one branch, one self-reviewed commit per slice and one PR, merged with a merge commit, never squashed.
- A PR opens with what changed in the design and why, with a link to its change diagram, or says the design did not change. In a public repository that is the diagram's edit link only: an Unpaged view or join link gives a collaborator seat to anyone who opens it. It then lists the checks run and shows screenshots for visible work.
- Address review comments as one batch: for each, find every place that does the same job and fix them the way their neighbours already do, then run the checks once and push once.
