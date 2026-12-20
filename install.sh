#!/bin/sh
# Links each agent's global files to this repository, so one copy feeds them all.
# Safe to run again. A real file already in a link's place is moved to
# ~/.working-with-ilie-backup/<time>/ first, never deleted.
set -eu

REPO=$(cd "$(dirname "$0")" && pwd)
BACKUP="$HOME/.working-with-ilie-backup/$(date +%Y%m%d-%H%M%S)"

link() {
  source="$REPO/$1"
  target="$2"
  mkdir -p "$(dirname "$target")"
  if [ -L "$target" ] && [ "$(readlink "$target")" = "$source" ]; then
    echo "already linked: $target"
    return
  fi
  if [ -e "$target" ] || [ -L "$target" ]; then
    mkdir -p "$BACKUP"
    mv "$target" "$BACKUP/$(echo "$target" | sed "s|^$HOME/||; s|/|__|g")"
    echo "moved the old file to $BACKUP: $target"
  fi
  ln -s "$source" "$target"
  echo "linked: $target -> $source"
}

# The rules every agent reads in every project.
link global-rules.md "$HOME/.claude/CLAUDE.md"
link global-rules.md "$HOME/.codex/AGENTS.md"
link global-rules.md "$HOME/.gemini/GEMINI.md"

# Claude Code's personal agent and skill.
link claude/agents/architect.md "$HOME/.claude/agents/architect.md"
link claude/skills/setup-pipeline "$HOME/.claude/skills/setup-pipeline"

# Antigravity (App and CLI): native subagent frontmatter + shared skill.
link antigravity/agents/architect.md "$HOME/.gemini/config/agents/architect.md"
link claude/skills/setup-pipeline "$HOME/.gemini/config/skills/setup-pipeline"

# Codex: shared skill (Codex has no global custom-subagents folder).
link claude/skills/setup-pipeline "$HOME/.codex/skills/setup-pipeline"

# The GitHub Copilot app (and Copilot CLI): the same rules, agent and skill.
# Copilot reads the agent's Claude tool names as its own (Read is its view tool).
COPILOT="${COPILOT_HOME:-$HOME/.copilot}"
link global-rules.md "$COPILOT/copilot-instructions.md"
link claude/agents/architect.md "$COPILOT/agents/architect.agent.md"
link claude/skills/setup-pipeline "$COPILOT/skills/setup-pipeline"
