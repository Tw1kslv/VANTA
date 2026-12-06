#!/usr/bin/env bash
# Build playable Linux and Windows binaries.
#
#   tools/build.sh            # both targets
#   tools/build.sh linux      # one target (linux|windows)
#
# Godot needs its export templates for the exact engine version. They are a
# ~1 GB download and are not part of this repository:
#   https://godotengine.org/download/  ->  Export templates
# Unzip the template archive into:
#   ~/.local/share/godot/export_templates/<version>/
set -euo pipefail

here="$(cd "$(dirname "$0")/.." && pwd)"
GODOT_BIN="${GODOT_BIN:-$HOME/bin/Godot_v4.7.2-stable_linux.x86_64}"
version="$("$GODOT_BIN" --version 2>/dev/null | sed 's/^Godot Engine v//; s/\.stable.*//' || true)"
templates="$HOME/.local/share/godot/export_templates/${version}.stable"

if [ ! -d "$templates" ]; then
  echo "Export templates for ${version}.stable are not installed." >&2
  echo "Download them from https://godotengine.org/download/ and unzip into:" >&2
  echo "  $templates" >&2
  exit 1
fi

mkdir -p "$here/build/linux" "$here/build/windows"
cd "$here"

target="${1:-all}"
if [ "$target" = "all" ] || [ "$target" = "linux" ]; then
  "$GODOT_BIN" --headless --path . --export-release "Linux" build/linux/VANTA.x86_64
  echo "built build/linux/VANTA.x86_64"
fi
if [ "$target" = "all" ] || [ "$target" = "windows" ]; then
  "$GODOT_BIN" --headless --path . --export-release "Windows Desktop" build/windows/VANTA.exe
  echo "built build/windows/VANTA.exe"
fi
