#!/bin/sh
# Links each agent's global files to this repository, so one copy feeds them all,
# and configures GitHub Copilot's user settings and Unpaged integration.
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
link global-rules.md "$HOME/.copilot/copilot-instructions.md"

# Personal agents and skills.
link claude/agents/architect.md "$HOME/.claude/agents/architect.md"
link claude/skills/setup-pipeline "$HOME/.claude/skills/setup-pipeline"
link copilot/agents/architect.agent.md "$HOME/.copilot/agents/architect.agent.md"
link claude/skills/setup-pipeline "$HOME/.copilot/skills/setup-pipeline"

# GitHub Copilot preferences, Unpaged marketplace, and Unpaged MCP server.
python3 - "$HOME" "$BACKUP" <<'PY'
import copy
import json
import os
import shutil
import sys
import tempfile

home, backup_dir = sys.argv[1], sys.argv[2]
copilot_dir = os.path.join(home, ".copilot")
os.makedirs(copilot_dir, exist_ok=True)


def backup_existing(path: str) -> None:
    os.makedirs(backup_dir, exist_ok=True)
    rel = path[len(home) + 1:] if path.startswith(home + "/") else os.path.basename(path)
    dest = os.path.join(backup_dir, rel.replace("/", "__"))
    shutil.move(path, dest)
    print(f"moved the old file to {backup_dir}: {path}")


def load_json_object(path: str):
    if os.path.islink(path):
        backup_existing(path)
        return {}, False
    if not os.path.exists(path):
        return {}, False
    try:
        with open(path, encoding="utf-8") as f:
            data = json.load(f)
        if isinstance(data, dict):
            return data, True
    except Exception:
        pass
    backup_existing(path)
    return {}, False


def write_json_if_changed(path: str, before: dict, existed: bool, after: dict) -> None:
    if existed and before == after:
        print(f"already configured: {path}")
        return
    fd, tmp_path = tempfile.mkstemp(prefix=".tmp-", dir=os.path.dirname(path))
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as f:
            json.dump(after, f, indent=2)
            f.write("\n")
        os.replace(tmp_path, path)
    except Exception:
        if os.path.exists(tmp_path):
            os.unlink(tmp_path)
        raise
    print(f"configured: {path}")


settings_path = os.path.join(copilot_dir, "settings.json")
settings_before, settings_existed = load_json_object(settings_path)
settings = copy.deepcopy(settings_before)
settings["includeCoAuthoredBy"] = False
settings["autoTier"] = "intelligence"
settings["effortLevel"] = "xhigh"
settings["planEffortLevel"] = "xhigh"
if not isinstance(settings.get("extraKnownMarketplaces"), dict):
    settings["extraKnownMarketplaces"] = {}
settings["extraKnownMarketplaces"]["unpaged"] = {
    "source": {
        "source": "github",
        "repo": "unpaged/plugins",
    }
}
if not isinstance(settings.get("enabledPlugins"), dict):
    settings["enabledPlugins"] = {}
settings["enabledPlugins"]["unpaged@unpaged"] = True
write_json_if_changed(settings_path, settings_before, settings_existed, settings)

mcp_path = os.path.join(copilot_dir, "mcp-config.json")
mcp_before, mcp_existed = load_json_object(mcp_path)
mcp = copy.deepcopy(mcp_before)
if not isinstance(mcp.get("mcpServers"), dict):
    mcp["mcpServers"] = {}
has_unpaged = any(
    isinstance(srv, dict) and srv.get("url") == "https://mcp.unpaged.io/mcp"
    for srv in mcp["mcpServers"].values()
)
if not has_unpaged:
    mcp["mcpServers"]["Unpaged"] = {
        "tools": ["*"],
        "type": "http",
        "url": "https://mcp.unpaged.io/mcp",
    }
write_json_if_changed(mcp_path, mcp_before, mcp_existed, mcp)
PY

# Install the Unpaged plugin in GitHub Copilot when its CLI runtime is present.
if [ -d "$HOME/.copilot/installed-plugins/unpaged/unpaged" ]; then
  echo "already installed: Copilot plugin unpaged@unpaged"
else
  COPILOT_BIN=""
  if command -v copilot >/dev/null 2>&1; then
    COPILOT_BIN=$(command -v copilot)
  elif [ -d "$HOME/Library/Caches/github-copilot-sdk/cli" ]; then
    COPILOT_BIN=$(ls -t "$HOME/Library/Caches/github-copilot-sdk/cli"/*/copilot 2>/dev/null | head -n 1 || true)
    if [ -n "$COPILOT_BIN" ] && [ ! -x "$COPILOT_BIN" ]; then
      COPILOT_BIN=""
    fi
  fi
  if [ -n "$COPILOT_BIN" ]; then
    if "$COPILOT_BIN" plugin install unpaged@unpaged >/dev/null 2>&1; then
      echo "installed: Copilot plugin unpaged@unpaged"
    else
      echo "note: could not install unpaged@unpaged automatically; open GitHub Copilot, sign in, and run install.sh again (or install Unpaged under Customize -> Plugins)"
    fi
  else
    echo "note: open GitHub Copilot once, then run install.sh again to install unpaged@unpaged (or install Unpaged under Customize -> Plugins)"
  fi
fi
