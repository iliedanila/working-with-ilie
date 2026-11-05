---
name: setup-pipeline
description: Replicate the unpaged setup in another repo — the starter AGENTS.md rules file, Claude PR reviews via claude-code-action on the user's Max subscription, plus the Beelink self-hosted runner. Use when Ilie starts a new project, or asks for "the same pipeline/review as unpaged", Claude-reviewed PRs, or free CI minutes in a new or existing repo.
---

# Set up the unpaged-style pipeline in this repo

Reference implementation (fetch files with `gh api repos/iliedanila/unpaged/contents/<path> --jq .content | base64 -d`):

- `.github/workflows/claude-review.yml` — the Claude PR review workflow
- `.github/workflows/_functions-tests.yml` — the `runner:` input pattern for keeping some callers on hosted runners
- `docs/self-hosted-runner.md` — Beelink runbook (box prereqs are already done)

## Part 0 — Project rules

If the repo has no `AGENTS.md`, start it from the starter kit in `~/workspace/working-with-ilie/new-project/` (`AGENTS.md` plus a `CLAUDE.md` that imports it). Fill in its commands, map and architecture sections from the repo itself; leave a section's comment in place when the repo gives nothing to say yet. The Claude review in CI reads only the repo's own files, never Ilie's personal rules, so the repo's rules file is the review bar in Part 1. If the repo already has an `AGENTS.md` or `CLAUDE.md`, keep it and suggest only the missing working-agreement lines.

## Part 1 — Claude PR review

1. Copy `claude-review.yml` from the reference repo. Keep: triggers (`opened, ready_for_review, synchronize, reopened`), draft skip, per-PR concurrency with cancel-in-progress, 60-min timeout, `claude_code_oauth_token` auth, the allowedTools list, and the `claude_args` pin `--model claude-opus-5` + `--effort max` (user decision 2026-07-24, reversing the earlier "ride the Max default" — the default resolved to `claude-sonnet-5`). No `--fallback-model`: an unavailable Opus 5 should fail loudly, not silently review on a weaker model. Both settings go through `claude_args`; `--max-tokens` is not a CLI flag and would fail the run.
2. Rewrite the prompt's review bar for THIS repo: if it has an AGENTS.md or CLAUDE.md (Part 0), make that the bar; otherwise correctness bugs, missing tests, and the repo's own conventions. Keep the output rules verbatim: inline comments per issue, ONE summary comment, no style nits, no invented findings on clean diffs.
3. Secret (user-only, interactive): `claude setup-token`, then `gh secret set CLAUDE_CODE_OAUTH_TOKEN --repo <owner>/<repo>`. The token is account-level — if the user saved one, it can be reused across repos.
4. Expect the anti-tamper green-skip: the action refuses to run until the workflow file exists identically on the default branch. The PR adding it "passes" in ~20s without reviewing; real reviews start on the first PR after merge. Verify with a small smoke PR (plant a subtle bug; close unmerged).

## Part 2 — Self-hosted runner (Beelink SER5, home LAN)

Runners are **repo-scoped** (personal account — no org-level runners), so each new repo needs its own runner instance(s) on the same box. Box prereqs (Docker, Chrome, swap, sleep-mask, systemd services) are done — only registration is needed.

1. Mint a registration token (valid 1h, reusable within it):
   `gh api -X POST repos/<owner>/<repo>/actions/runners/registration-token --jq .token`
2. On the Beelink (via `ssh` if the user has access set up from this machine — try `ssh beelink` / ask — otherwise hand the user this block), for N=1 (add N=2 only if the repo's CI benefits from parallel jobs):

   ```bash
   mkdir -p ~/actions-runner-<repo>-N && cd ~/actions-runner-<repo>-N
   RUNNER_URL=$(curl -s https://api.github.com/repos/actions/runner/releases/latest | jq -r '.assets[] | select(.name | test("^actions-runner-linux-x64-[0-9.]+\\.tar\\.gz$")) | .browser_download_url')
   curl -o actions-runner.tar.gz -L "$RUNNER_URL" && tar xzf actions-runner.tar.gz
   ./config.sh --url https://github.com/<owner>/<repo> --token <TOKEN> --name beelink-<repo>-N --labels beelink --unattended
   sudo ./svc.sh install $USER && sudo ./svc.sh start
   ```

   svc.sh installs a systemd system service: survives reboots, no login needed.
3. Retarget workflows with `runs-on: beelink`. Rule from unpaged: CI, staging deploys, and reviews go self-hosted; anything release/production-critical stays on `ubuntu-latest` (rare runs fit the free tier; releases must never depend on the home box). Use a `workflow_call` input defaulting to `ubuntu-latest` for shared/reusable workflows.
4. Verify with `gh api repos/<owner>/<repo>/actions/runners` (status online) — queued jobs get picked up automatically once the runner registers.

## Hard-won lessons — apply proactively

- The box has 12 threads vs 4 vCPU on hosted: **cap parallel test workers** (e.g. Jest `--maxWorkers=4`) for anything hitting a shared single-threaded resource (emulators, DBs). Symptom otherwise: mass hook/setup timeouts under concurrent jobs.
- When CI fails only on the runner: **re-run the failed job solo on an idle box first** — it cleanly separates contention from real breakage.
- Container actions (`uses: docker://...` or Docker-based actions) require a Linux runner — fine on the Beelink, impossible on macOS runners. Never propose the user's laptop as a runner (sleeps, travels, port collisions with dev servers).
- If jobs sit queued forever: the runner label doesn't exist yet or the box is offline — check runners before debugging workflows.
