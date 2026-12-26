#!/bin/zsh
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
GODOT_BIN="/Users/li/Desktop/downloads/Godot.app/Contents/MacOS/Godot"
if [ ! -x "$GODOT_BIN" ]; then
  echo "未找到 Godot：$GODOT_BIN"
  exit 1
fi
exec "$GODOT_BIN" --path "$SCRIPT_DIR" --windowed --resolution 1280x720 "$@"
