# Working with Ilie

The rules and helpers that every coding agent on this machine uses, in every project. One copy here feeds Claude Code, Codex, Antigravity and GitHub Copilot.

## What is in it

| File | What it is | Where the agents read it |
| --- | --- | --- |
| `global-rules.md` | How to work with Ilie: talking, decisions, checks, scope, git, PRs, CI, public copy | `~/.claude/CLAUDE.md`, `~/.codex/AGENTS.md`, `~/.gemini/GEMINI.md` (Antigravity; Gemini CLI reads it too), `~/.copilot/copilot-instructions.md` |
| `claude/agents/architect.md` | The architecture reviewer agent | `~/.claude/agents/architect.md` |
| `copilot/agents/architect.agent.md` | The architecture reviewer agent, using GitHub Copilot's tool names | `~/.copilot/agents/architect.agent.md` |
| `claude/skills/setup-pipeline/` | Sets a repo up the way unpaged is: the starter rules file, Claude PR reviews, the Beelink runner | `~/.claude/skills/setup-pipeline`, `~/.copilot/skills/setup-pipeline` |
| `new-project/` | Starter `AGENTS.md` and `CLAUDE.md` for a new repository | copied into the repo by setup-pipeline |

Each "where" path is a link to the file here, so a change here reaches every agent at once.

## Set up a new machine

```bash
gh repo clone iliedanila/working-with-ilie ~/workspace/working-with-ilie
```

```bash
~/workspace/working-with-ilie/install.sh
```

The script makes the links and configures GitHub Copilot (`~/.copilot/settings.json` and `~/.copilot/mcp-config.json`: no AI co-author lines on commits, Intelligence tier, maximum reasoning effort, the Unpaged plugin marketplace and the Unpaged MCP server, plus installing `unpaged@unpaged` when the Copilot runtime is already unpacked). A real file already in a link's place is moved to `~/.working-with-ilie-backup/<time>/`, never deleted. Running it again changes nothing.

On a new Mac using the GitHub Copilot desktop app, finish these one-time UI steps in the app:

1. Open **GitHub Copilot** and sign in to GitHub (if you ran `install.sh` before opening the app once, run `~/workspace/working-with-ilie/install.sh` one more time so it installs the Unpaged plugin).
2. Open **Settings** and turn off adding Copilot as a commit co-author (the desktop app stores its own commit co-author toggle separately from `~/.copilot/settings.json`).
3. Click **Customize** in the sidebar, choose **MCP**, and sign in to **Unpaged** so visual plans and canvas tools can reach your account.
4. Keep **Settings → Sessions → Instructions → App instructions** empty for local folders and worktrees — local sessions already load `~/.copilot/copilot-instructions.md`, so pasting the rules there too would send them twice. Paste `global-rules.md` there only if you run remote Cloud sessions on GitHub's servers.

## Change a rule

Edit `global-rules.md` here on a branch, open a PR and merge it. The links mean the checked-out version is the one the agents read, from the next session on.

Keep `global-rules.md` under 10,000 bytes (about 2,500 tokens): every session of every agent loads it before the first message. Antigravity also cuts any rules file at 24,000 bytes and fits all its always-loaded rules into 20,000 tokens. Adding a rule means tightening or merging another. Check with `wc -c global-rules.md`.

What does not belong here: rules about one product (they go in that repository's `AGENTS.md`), and the agents' memory notes (they quote conversations and stay on this machine).

## Start a new project

Ask the agent to set the project up (the setup-pipeline skill). It copies `new-project/AGENTS.md` and `new-project/CLAUDE.md` into the repo and fills in the commands, map and architecture sections. Reviewers in CI read only the repository's own files, so the repo's `AGENTS.md` is what they hold a PR to.
