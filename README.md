# Working with Ilie

The rules and helpers that every coding agent on this machine uses, in every project. One copy here feeds Claude Code, Codex, Antigravity and the GitHub Copilot app.

## What is in it

| File | What it is | Where the agents read it |
| --- | --- | --- |
| `global-rules.md` | How to work with Ilie: architect and implementer, talking, decisions, checks, scope, building, git, PRs, CI, public copy | `~/.claude/CLAUDE.md`, `~/.codex/AGENTS.md`, `~/.gemini/GEMINI.md` (Antigravity; Gemini CLI reads it too), `~/.copilot/copilot-instructions.md` (the Copilot app and Copilot CLI) |
| `claude/agents/architect.md` | The architecture reviewer agent, Ilie's second pair of eyes on the design (Claude & Copilot tool frontmatter) | `~/.claude/agents/architect.md`, `~/.copilot/agents/architect.agent.md` |
| `antigravity/agents/architect.md` | The same architecture reviewer with Antigravity-native tool frontmatter (`subagent: true`) | `~/.gemini/config/agents/architect.md` |
| `claude/skills/setup-pipeline/` | Sets a repo up with the starter rules file plus OwnRunner local CI and zero-YAML PR reviews | `~/.claude/skills/setup-pipeline`, `~/.copilot/skills/setup-pipeline`, `~/.gemini/config/skills/setup-pipeline`, `~/.codex/skills/setup-pipeline` |
| `new-project/` | Starter `AGENTS.md` and `CLAUDE.md` for a new repository | copied into the repo by setup-pipeline |

Each "where" path is a link to the file here, so a change here reaches every agent at once.

## Set up a new machine

### macOS and Linux

```bash
gh repo clone iliedanila/working-with-ilie ~/workspace/working-with-ilie
```

```bash
~/workspace/working-with-ilie/install.sh
```

### Windows

Turn on Developer Mode in Windows Settings, or open PowerShell as Administrator, so Windows allows symbolic links. Then run in PowerShell:

```powershell
gh repo clone iliedanila/working-with-ilie $HOME\workspace\working-with-ilie
```

```powershell
powershell -ExecutionPolicy Bypass -File $HOME\workspace\working-with-ilie\install.ps1
```

The script makes the links. A real file already in a link's place is moved to `~/.working-with-ilie-backup/<time>/`, never deleted. Running it again changes nothing. If `COPILOT_HOME` is set, the Copilot links go there instead of `~/.copilot`.

In the Copilot app the rules, the architect agent and the setup-pipeline skill apply from the next new chat. The skill shows under Customize → Installed → Skills as "Personal"; the rules and the agent show only inside a chat.

## Change a rule

Edit `global-rules.md` here on a branch, open a PR and merge it. The links mean the checked-out version is the one the agents read, from the next session on.

Keep `global-rules.md` under 12,000 bytes (about 3,000 tokens), a hard cap: every session of every agent loads it before the first message. The room is for clear wording, not for more rules. Antigravity also cuts any rules file at 24,000 bytes and fits all its always-loaded rules into 20,000 tokens. Adding a rule means merging or removing another, never clipping words that carry meaning. Check with `wc -c global-rules.md`.

What does not belong here: rules about one product (they go in that repository's `AGENTS.md`), and the agents' memory notes (they quote conversations and stay on this machine).

## Start a new project

Ask the agent to set the project up (the setup-pipeline skill). It copies `new-project/AGENTS.md` and `new-project/CLAUDE.md` into the repo and fills in the commands, repository map and architecture sections, and offers to draw the project's architecture map once there is code. Automated PR reviewers read only the repository's own files, so the repo's `AGENTS.md` is what they hold a PR to.
