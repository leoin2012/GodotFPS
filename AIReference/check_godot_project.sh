#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/tool_paths.env"

"$GODOT_CONSOLE_EXE" --headless --path "$GODOT_PROJECT_DIR" --editor --quit
