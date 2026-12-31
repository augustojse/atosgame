#!/usr/bin/env bash
# The digging test (step G1). It builds the mesher, runs the test scene with no
# sound and writes a report and screenshots.
# Usage: bash tools/dig_test.sh [--gpu N] [--out DIR]
#   --gpu N   graphics card number for Godot (ajse-nitrok: 1 is the GTX 1650)
# GODOT can name the Godot 4.8 program. SCONS can name scons.
set -euo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd)
gpu=() out=""
while [ $# -gt 0 ]; do
  case "$1" in
    --gpu) gpu=(--gpu-index "$2"); shift 2 ;;
    --out) out=$2; shift 2 ;;
    *) echo "dig test: unknown option $1" >&2; exit 2 ;;
  esac
done
godot=${GODOT:-$(command -v godot || find "$repo/.." -maxdepth 2 -type f -name 'Godot_v4.8*linux.x86_64' 2>/dev/null | head -n1)}
[ -n "$godot" ] || { echo "dig test: Godot not found. Set GODOT=/path/to/godot" >&2; exit 2; }
GODOT=$godot bash "$repo/tools/build_native.sh" linux
# A shell that did not start in the desktop session still needs the display.
if [ -z "${WAYLAND_DISPLAY:-}${DISPLAY:-}" ]; then
  export XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}
  export WAYLAND_DISPLAY=wayland-0
fi
[ -n "$out" ] || out="$repo/production/qa/evidence/dig/$(date -u +%Y-%m-%d-%H%M)-$(uname -n)"
mkdir -p "$out"
out=$(cd "$out" && pwd)
"$godot" --headless --path "$repo" --import >/dev/null 2>&1 || { echo "dig test: import failed" >&2; exit 1; }
rm -f "$out/report.md"
"$godot" --path "$repo" --audio-driver Dummy --fullscreen --resolution 1920x1080 "${gpu[@]}" \
  -s res://tools/dig_test.gd -- --no-menu --out="$out" 2>&1 | tee "$out/run.log"
[ -s "$out/report.md" ] || { echo "dig test: no report, see $out/run.log" >&2; exit 1; }
if grep -E 'SCRIPT ERROR|Parse Error' "$out/run.log"; then
  echo "dig test: script errors" >&2
  exit 1
fi
echo "dig test: report $out/report.md"
