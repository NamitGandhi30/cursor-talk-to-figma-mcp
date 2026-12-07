#!/bin/bash
# Builds the MCP server from this checkout and points Cursor and Claude Code at
# it, so everyone using this repo runs the local source instead of the
# published npm package (which lags behind).
#
# The config needs an absolute path (editors start MCP servers from arbitrary
# working directories), so it is worked out per machine here rather than
# checked in.
#
# SETUP_DRY_RUN=1 prints what would be written without changing any config.
set -e

cd "$(dirname "$0")/.."

# Absolute repo path. On Windows (Git Bash/MSYS) `pwd -W` gives D:/... form,
# which Windows editors and bun can read.
if pwd -W >/dev/null 2>&1; then
  REPO_DIR="$(pwd -W)"
else
  REPO_DIR="$(pwd)"
fi
SERVER_PATH="$REPO_DIR/dist/server.js"

MCP_CONFIG='{
  "mcpServers": {
    "TalkToFigma": {
      "command": "bun",
      "args": [
        "'"$SERVER_PATH"'"
      ]
    }
  }
}'

if [ -n "$SETUP_DRY_RUN" ]; then
  echo "Server path: $SERVER_PATH"
  echo "Would write .cursor/mcp.json:"
  echo "$MCP_CONFIG"
  echo "Would run: claude mcp add --scope local TalkToFigma -- bun $SERVER_PATH"
  exit 0
fi

bun install
bun run build

# Cursor: .cursor/mcp.json is gitignored, so a per-machine path is fine.
mkdir -p .cursor
echo "$MCP_CONFIG" > .cursor/mcp.json
echo "✓ Cursor MCP config written to .cursor/mcp.json ($SERVER_PATH)"

# Claude Code: add a local-scope server for this project. It takes precedence
# over the checked-in .mcp.json without modifying it.
if command -v claude >/dev/null 2>&1; then
  claude mcp remove --scope local TalkToFigma >/dev/null 2>&1 || true
  claude mcp add --scope local TalkToFigma -- bun "$SERVER_PATH"
  echo "✓ Claude Code local MCP server added ($SERVER_PATH)"
else
  echo "! Claude Code CLI not found. To use this build from Claude Code, run:"
  echo "  claude mcp add --scope local TalkToFigma -- bun \"$SERVER_PATH\""
fi

echo ""
echo "Next: restart Cursor/Claude Code, run 'bun socket', and re-run the plugin in Figma"
echo "(Plugins -> Development -> Cursor MCP Plugin, linked from src/cursor_mcp_plugin/manifest.json)."
