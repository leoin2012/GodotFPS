#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/tool_paths.env"

mkdir -p "$GODOT_PROJECT_DIR/assets/weapons"
"$BLENDER_EXE" --background --python "$SCRIPT_DIR/export_blender_assets.py" -- "$ALPW_BLEND_ZIP" "$GODOT_PROJECT_DIR/assets/weapons" --limit 1
