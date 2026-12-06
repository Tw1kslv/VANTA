#!/usr/bin/env bash
# Capture the shell and every app with no GPU and no root.
#
#   tools/screenshots.sh            # full sheet into screenshots/live/
#   tools/screenshots.sh --install  # only build the private render stack
#
# Requires: a Godot 4.7 binary (GODOT_BIN or ~/bin/Godot_v4.7.2-stable_linux.x86_64)
# and user namespaces (unshare -r) when not running as root.
set -euo pipefail

here="$(cd "$(dirname "$0")/.." && pwd)"
GODOT_BIN="${GODOT_BIN:-$HOME/bin/Godot_v4.7.2-stable_linux.x86_64}"
if [ ! -x "$GODOT_BIN" ]; then
  echo "Godot binary not found: $GODOT_BIN (set GODOT_BIN)" >&2
  exit 1
fi

"$here/tools/setup_capture_env.sh"
# shellcheck disable=SC1090
source "$HOME/.vanta-capture/env.sh"
if [ "${1:-}" = "--install" ]; then
  exit 0
fi

run_game() {
  cd "$here"
  DISPLAY=:99 timeout 900 "$GODOT_BIN" --path . \
    --display-driver x11 --rendering-driver vulkan \
    --resolution 1920x1080 --fixed-fps 30 \
    res://tools/capture_shots.tscn 2>&1 \
    | grep -v "Could not resolve keysym" || true
}

if [ "${VANTA_CAPTURE_NATIVE:-0}" = "1" ]; then
  # Packages are installed on the system; still need a display for the window.
  Xvfb :99 -screen 0 1920x1080x24 -nolisten tcp >/tmp/vanta-xvfb.log 2>&1 &
  xvfb_pid=$!
  trap 'kill $xvfb_pid 2>/dev/null || true' EXIT
  sleep 2
  run_game
else
  # xkbcomp is exec'd from /usr/bin by the X server, and the X keyboard data is
  # read from /usr/share/X11. Both live in the private sysroot, so mount them
  # over the system paths inside a private mount namespace (removed on exit).
  rm -rf "$VANTA_CAPTURE_ROOT/overlay" "$VANTA_CAPTURE_ROOT/work"
  mkdir -p "$VANTA_CAPTURE_ROOT/overlay" "$VANTA_CAPTURE_ROOT/work"
  cp "$VANTA_CAPTURE_ROOT/xkbin/xkbcomp" "$VANTA_CAPTURE_ROOT/overlay/xkbcomp"
  rm -f /tmp/.X99-lock
  CAPTURE_HERE="$here" CAPTURE_GODOT="$GODOT_BIN" CAPTURE_ENV="$HOME/.vanta-capture/env.sh" \
  unshare -rm bash -c '
    set -e
    source "$CAPTURE_ENV"
    mount --bind "$VANTA_CAPTURE_SYS/usr/share" /usr/share
    mount -t overlay overlay \
      -o lowerdir=/usr/bin,upperdir="$VANTA_CAPTURE_ROOT/overlay",workdir="$VANTA_CAPTURE_ROOT/work" /usr/bin
    "$VANTA_CAPTURE_SYS/usr/bin/Xvfb" :99 -screen 0 1920x1080x24 -nolisten tcp >/tmp/vanta-xvfb.log 2>&1 &
    xvfb_pid=$!
    trap "kill $xvfb_pid 2>/dev/null || true" EXIT
    sleep 2
    cd "$CAPTURE_HERE"
    DISPLAY=:99 timeout 900 "$CAPTURE_GODOT" --path . \
      --display-driver x11 --rendering-driver vulkan \
      --resolution 1920x1080 --fixed-fps 30 \
      res://tools/capture_shots.tscn 2>&1 \
      | grep -v "Could not resolve keysym" || true
  '
fi
