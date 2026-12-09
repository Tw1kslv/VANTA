#!/usr/bin/env bash
# Compare screenshots/live against screenshots/baseline.
#
#   tools/screenshot_diff.sh            # compare
#   tools/screenshot_diff.sh --accept   # copy the live sheet over the baseline
#
# The baseline is committed. Accept only after looking at the live images.
set -euo pipefail

here="$(cd "$(dirname "$0")/.." && pwd)"
GODOT_BIN="${GODOT_BIN:-$HOME/bin/Godot_v4.7.2-stable_linux.x86_64}"
if [ ! -x "$GODOT_BIN" ]; then
  echo "Godot binary not found: $GODOT_BIN (set GODOT_BIN)" >&2
  exit 1
fi

if [ "${1:-}" = "--accept" ]; then
  if [ ! -d "$here/screenshots/live" ]; then
    echo "No live capture to accept. Run tools/screenshots.sh first." >&2
    exit 1
  fi
  rm -rf "$here/screenshots/baseline"
  mkdir -p "$here/screenshots/baseline"
  cp "$here"/screenshots/live/*.png "$here/screenshots/baseline/"
  echo "Baseline updated from screenshots/live."
  exit 0
fi

cd "$here"
"$GODOT_BIN" --headless --path . res://tools/compare_shots.tscn 2>&1 | tee /tmp/shot-diff.log
grep -q "^SHOT_DIFF_FAILS=0" /tmp/shot-diff.log
