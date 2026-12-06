#!/usr/bin/env bash
# Build a private software-rendering stack for screenshots.
#
# The capture host has no GPU, no X server and no root. Godot's own headless
# mode never draws, so this script assembles the pieces Xvfb and lavapipe need
# inside $HOME/.vanta-capture/sysroot using `apt-get download` (no install, no
# system changes) and writes an env file the capture script sources.
set -euo pipefail

ROOT="${VANTA_CAPTURE_ROOT:-$HOME/.vanta-capture}"
SYS="$ROOT/sysroot"
DEBS="$ROOT/debs"
ENVF="$ROOT/env.sh"

# Everything below is either the X server, its libraries, or Mesa's software
# Vulkan driver (lavapipe). LLVM is lavapipe's compiler backend.
PACKAGES=(
  xvfb xkb-data x11-xkb-utils x11-utils libxkbfile1
  libglx0 libglvnd0 libglx-mesa0 libgl1 libglapi-mesa libgl1-mesa-dri
  libegl1 libegl-mesa0 libgles2 libllvm20
  libvulkan1 mesa-vulkan-drivers vulkan-tools
  libx11-6 libx11-data libx11-xcb1 libxau6 libxdmcp6 libxcb1 libxcb-glx0
  libxcb-shm0 libxcb-dri2-0 libxcb-dri3-0 libxcb-present0 libxcb-sync1
  libxcb-xfixes0 libxcb-randr0 libxext6 libxrender1 libxfixes3 libxi6
  libxinerama1 libxrandr2 libxcursor1 libxfont2 libfontenc1 libxkbcommon0
  libpixman-1-0 libdrm2 libunwind8 libfreetype6 libfontconfig1 libexpat1
  libpng16-16t64 libbrotli1 libbz2-1.0 libzstd1 libbsd0 libmd0 libuuid1
  libwayland-client0
)

if [ -x "$SYS/usr/bin/Xvfb" ] && [ -f "$ENVF" ]; then
  echo "capture env already present at $ROOT"
  exit 0
fi

mkdir -p "$SYS" "$DEBS" "$ROOT/apt/lists/partial" "$ROOT/apt/cache/archives/partial"
touch "$ROOT/apt/status"
APT_OPTS=(
  -o "Dir::State::lists=$ROOT/apt/lists"
  -o "Dir::Cache=$ROOT/apt/cache"
  -o "Dir::State::status=$ROOT/apt/status"
  -o Debug::NoLocking=1
)
if [ "$(id -u)" = "0" ]; then
  # Root can install normally and skip the private extraction.
  apt-get update -qq
  DEBIAN_FRONTEND=noninteractive apt-get install -y -qq "${PACKAGES[@]}"
  cat > "$ENVF" <<EOF
export VANTA_CAPTURE_NATIVE=1
EOF
  echo "installed capture packages system-wide"
  exit 0
fi

echo "downloading ${#PACKAGES[@]} packages (no install)"
apt-get "${APT_OPTS[@]}" update -qq >/dev/null 2>&1 || true
(cd "$DEBS" && apt-get "${APT_OPTS[@]}" download -qq "${PACKAGES[@]}" 2>&1 | tail -2)
for f in "$DEBS"/*.deb; do
  dpkg-deb -x "$f" "$SYS"
done

# xkbcomp must be reachable at /usr/bin/xkbcomp (the X server execs that exact
# path); screenshots.sh overlays it into /usr/bin inside a private mount
# namespace, and the ICD JSON points at this sysroot rather than /usr/lib.
mkdir -p "$ROOT/xkbin"
cp "$SYS/usr/bin/xkbcomp" "$ROOT/xkbin/xkbcomp"
cat > "$ROOT/lvp_icd.json" <<EOF
{"file_format_version":"1.0.0","ICD":{"library_path":"$SYS/usr/lib/x86_64-linux-gnu/libvulkan_lvp.so","api_version":"1.3.275"}}
EOF
cat > "$ENVF" <<EOF
export VANTA_CAPTURE_ROOT="$ROOT"
export VANTA_CAPTURE_SYS="$SYS"
export LD_LIBRARY_PATH="$SYS/usr/lib/x86_64-linux-gnu:$SYS/lib/x86_64-linux-gnu"
export VK_ICD_FILENAMES="$ROOT/lvp_icd.json"
export LIBGL_DRIVERS_PATH="$SYS/usr/lib/x86_64-linux-gnu/dri"
export __EGL_VENDOR_LIBRARY_FILENAMES="$SYS/usr/share/glvnd/egl_vendor.d/50_mesa.json"
EOF
echo "capture env ready at $ROOT"
