#!/usr/bin/env bash
# One command for the performance report: the benchmark route, then the fixed
# screenshots. It records the state of the computer, because that changes results.
# Usage: bash tools/bench.sh [--gpu N] [--out DIR] [--minutes M] [--no-shots] [--allow-busy]
#   --gpu N      graphics card number for Godot (ajse-nitrok: 1 is the GTX 1650)
#   --minutes M  length of the long run scene (default 1; the hitch target uses 10)
#   --allow-busy measure even if another Godot runs; the report says so
# Runs are silent: --audio-driver Dummy, because runs can happen at night.
# GODOT can name the Godot 4.8 program. Do not use the computer during the run.
set -euo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd)
gpu=() out="" route=60 shots=1 allow_busy=0
while [ $# -gt 0 ]; do
  case "$1" in
    --gpu) gpu=(--gpu-index "$2"); shift 2 ;;
    --out) out=$2; shift 2 ;;
    --minutes) route=$(awk -v m="$2" 'BEGIN { printf "%d", m * 60 }'); shift 2 ;;
    --no-shots) shots=0; shift ;;
    --allow-busy) allow_busy=1; shift ;;
    *) echo "bench: unknown option $1" >&2; exit 2 ;;
  esac
done

godot=${GODOT:-$(command -v godot || true)}
if [ -z "$godot" ]; then
  # A copy next to the repository, as on the test PC.
  godot=$(find "$repo/.." -maxdepth 2 -type f -name 'Godot_v4.8*linux.x86_64' 2>/dev/null | head -n1)
fi
[ -n "$godot" ] || { echo "bench: Godot not found. Set GODOT=/path/to/godot" >&2; exit 2; }

# A second Godot process takes processor and graphics time and spoils the numbers.
godots() { pgrep -ci '^godot' || true; }
other=$(godots)
if [ "$other" -gt 0 ] && [ "$allow_busy" = 0 ]; then
  echo "bench: $other other Godot process(es) run. Close them, or use --allow-busy." >&2
  exit 3
fi

# A shell that did not start in the desktop session still needs the display.
if [ -z "${WAYLAND_DISPLAY:-}${DISPLAY:-}" ]; then
  export XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}
  export WAYLAND_DISPLAY=wayland-0
  [ -S "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" ] || { echo "bench: no display found" >&2; exit 2; }
fi

[ -n "$out" ] || out="$repo/production/qa/evidence/bench/$(date -u +%Y-%m-%d-%H%M)-$(uname -n)"
mkdir -p "$out"
out=$(cd "$out" && pwd)

"$godot" --headless --path "$repo" --import >/dev/null 2>&1 || { echo "bench: import failed" >&2; exit 1; }

# Processor use by everything else, measured before the game starts.
read -r -a a < <(head -n1 /proc/stat)
sleep 3
read -r -a b < <(head -n1 /proc/stat)
total=0
for i in 1 2 3 4 5 6 7 8; do total=$((total + ${b[i]} - ${a[i]})); done
idle=$((${b[4]} + ${b[5]} - ${a[4]} - ${a[5]}))
BENCH_CPU_BUSY=$(awk -v t="$total" -v i="$idle" 'BEGIN { printf "%.0f", (t > 0 ? 100 * (t - i) / t : 0) }')
BENCH_RAM_AVAILABLE_MB=$(awk '/^MemAvailable:/ { printf "%d", $2 / 1024 }' /proc/meminfo)
BENCH_COMMIT=$(git -C "$repo" rev-parse --short HEAD 2>/dev/null || echo unknown)
[ -z "$(git -C "$repo" status --porcelain -- src data tools project.godot 2>/dev/null)" ] ||
  BENCH_COMMIT="$BENCH_COMMIT with local changes"
cache="${XDG_DATA_HOME:-$HOME/.local/share}/godot/app_userdata/Atos/shader_cache"
BENCH_SHADER_CACHE=no
[ -d "$cache" ] && BENCH_SHADER_CACHE=yes
export BENCH_CPU_BUSY BENCH_RAM_AVAILABLE_MB BENCH_COMMIT BENCH_SHADER_CACHE

rm -f "$out/report.md" "$out/report.json" "$out/other-godot"
# Watch during the run for a Godot that starts later.
(while sleep 2; do [ "$(godots)" -le 1 ] || touch "$out/other-godot"; done) &
watcher=$!
trap 'kill "$watcher" 2>/dev/null || true' EXIT
# Fullscreen, because a desktop window loses height to its title bar.
"$godot" --path "$repo" --audio-driver Dummy --fullscreen --resolution 1920x1080 "${gpu[@]}" -- --bench="$out" --route="$route" 2>&1 |
  tee "$out/run.log"
[ -s "$out/report.md" ] || { echo "bench: no report was written, see $out/run.log" >&2; exit 1; }
kill "$watcher" 2>/dev/null || true
if [ "$other" -gt 0 ] || [ -f "$out/other-godot" ]; then
  sed -i '1a\\n**Warning: another Godot process ran during this measurement. Do not use these numbers.**' "$out/report.md"
  echo "bench: another Godot process ran; the report is marked" >&2
  rm -f "$out/other-godot"
fi

if [ "$shots" = 1 ]; then
  "$godot" --path "$repo" --audio-driver Dummy --resolution 1280x720 "${gpu[@]}" -- --shots="$out/shots" 2>&1 |
    tee -a "$out/run.log"
  [ -s "$out/shots/shots.md" ] || { echo "bench: the screenshots failed, see $out/run.log" >&2; exit 1; }
  { echo; cat "$out/shots/shots.md"; } >>"$out/report.md"
fi

if grep -E 'SCRIPT ERROR|Parse Error' "$out/run.log"; then
  echo "bench: the game reported script errors" >&2
  exit 1
fi
echo "bench: report $out/report.md"
