---
name: setup-pipeline
description: Set up a repository with Ilie's standard pipeline — the starter AGENTS.md rules file plus OwnRunner local CI (ephemeral ARM64 Linux VMs and native Apple Silicon macOS lane) and zero-YAML local subscription PR reviews. Use when Ilie starts a new project, or asks for "the same pipeline/review as unpaged/ownrunner", automated PR reviews, or free local CI in a new or existing repo.
---

# Set up the OwnRunner pipeline in this repo

Reference implementations (fetch with `gh api repos/<owner>/<repo>/contents/<path> --jq .content | base64 -d`):

- `iliedanila/unpaged`: `docs/self-hosted-runner.md` — full OwnRunner topology, security posture and operations
- `iliedanila/ownrunner`: `.github/workflows/ci.yml` — private-repo Linux VM + macOS runner variable pattern
- `iliedanila/Portside`: `.github/workflows/ci.yml` — macOS CI and release runner variable pattern
- `unpaged/plugins`: `.github/workflows/ci.yml` — public-repo fork-PR routing to `ubuntu-latest`

## Part 0 — Project rules

If the repo has no `AGENTS.md`, copy `~/workspace/working-with-ilie/new-project/AGENTS.md` and `CLAUDE.md` into the repo root. Fill in the commands, repository map, read-before-changing, and architecture rules from the repo itself; leave a section's comment in place when the repo gives nothing to say yet.

Once the repo has code, offer Ilie its architecture map: `/unpaged:architecture` draws it in Claude Code, Copilot and Antigravity. Unpaged's Codex plugin has no architecture command, so in Codex say so and leave drawing the map to one of the others. Link the canvas in the `AGENTS.md` architecture map section. In a public repository use the canvas's edit link only, never a view or join link: those give a collaborator seat to anyone who opens them.

OwnRunner's sandboxed PR reviewers read only the repository's own files, never Ilie's personal global rules, so every review bar (SOLID, ADRs, no AI attribution, architecture boundaries, test requirements) must live in `AGENTS.md`. If the repo already has an `AGENTS.md` or `CLAUDE.md`, keep it and suggest only the missing working-agreement lines.

## Part 1 — OwnRunner local CI (Linux VM + macOS lane)

Since December 2026, all local CI and releases run on Ilie's Apple Silicon Mac through **OwnRunner** (Beelink SER5 and Mac OrbStack are retired):

- **`ownrunner-linux`**: ephemeral ARM64 Ubuntu 24.04 microVMs (`Virtualization.framework`, APFS `clonefile` rootfs destroyed on exit, isolated kernel/network/`/tmp`, Docker `overlay2`, persistent caches, optional Rosetta `linux/amd64` Docker builds, zero host filesystem mounts).
- **`ownrunner-macos`**: native Apple Silicon macOS + Xcode lane with fresh per-job workspaces and temporary keychains.

Setup steps:

1. Target OwnRunner via repository-variable expressions so fallback or hosted overrides work cleanly without editing YAML:
   - **Private repo Linux job:** `runs-on: ${{ vars.OWNRUNNER_LINUX_RUNNER || 'ownrunner-linux' }}`
   - **Private repo macOS job:** `runs-on: ${{ vars.OWNRUNNER_MACOS_RUNNER || 'ownrunner-macos' }}`
   - **Public repo Linux job (fork PR safety):** route fork PRs and `pull_request_target` to hosted runners:
     `runs-on: ${{ ((github.event_name == 'pull_request' && github.event.pull_request.head.repo.full_name != github.repository) || github.event_name == 'pull_request_target') && 'ubuntu-latest' || vars.OWNRUNNER_LINUX_RUNNER || 'ownrunner-linux' }}`
   - **Public repo macOS job:** never route untrusted fork PRs or `pull_request_target` to native `ownrunner-macos` (OwnRunner fails closed on fork runs).
2. Add the repository in the **OwnRunner** Mac app under the Repositories tab (or accept OwnRunner's generated workflow-update PR). Enable Rosetta only if the repo builds `linux/amd64` Docker images.
3. Keep CI, staging/production deploys, and releases on OwnRunner by default — do not silently carve releases out to GitHub-hosted runners unless Ilie asks for a hosted fallback.
4. Verify a test push or `workflow_dispatch` picks up on `ownrunner-linux` / `ownrunner-macos` (`gh run list` / `gh run view`).

## Part 2 — Zero-YAML automated PR reviews (OwnRunner)

- **Do not add GitHub Actions review workflows** (`claude-review.yml`, `gemini-review.yml`) and **do not add `CLAUDE_CODE_OAUTH_TOKEN` or LLM API keys** to GitHub secrets. All GitHub Actions review workflows were retired across Ilie's repos in favor of OwnRunner's built-in reviews.
- Enable code review for the repository inside OwnRunner (`sandboxedMacCLI` backend). OwnRunner runs Ilie's local subscription CLIs (`agy` for Gemini, `claude`, `codex`) with host-configured model and reasoning effort in a read-only macOS sandbox with GitHub and cloud credentials stripped, and unconditionally denies outside fork PRs.
- Make sure the repo's `AGENTS.md` (Part 0) captures all project-specific review criteria and invariants.

## Hard-won lessons — apply proactively

- **Never restart or quit Ilie's running OwnRunner app** while CI jobs or deploys are active — restarting OwnRunner cancels in-flight runs.
- **macOS signed/notarized DMG releases on `ownrunner-macos`** require the Mac to stay unlocked in a logged-in desktop session (screen auto-lock seals the Keychain and breaks Finder DMG layout).
- **If jobs sit queued >2 minutes** with nothing in progress, check whether the Mac was asleep or OwnRunner is paused before debugging workflow YAML.
- **If you need an emergency hosted fallback** (e.g. Mac offline), cancel any already-queued run first (changing variables does not retarget queued jobs), temporarily set `OWNRUNNER_LINUX_RUNNER` / `OWNRUNNER_MACOS_RUNNER` to a hosted runner label, dispatch, and reset the variable afterward.
