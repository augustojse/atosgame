#!/usr/bin/env bash
# Every required check in one command. CI and agents run the same script.
# Usage: bash tools/ci/check.sh [repo-root]
# Exits non-zero and lists each failure. A check that cannot run is a failure.
set -u
cd "${1:-$(git rev-parse --show-toplevel)}" || exit 2
fails=()
fail() { fails+=("$1"); }

# Tracked and new files; ignored files are not part of the project.
files() { git ls-files --cached --others --exclude-standard -- "$@"; }

while IFS= read -r f; do
  [ -f "$f" ] || continue
  bash -n "$f" 2>/dev/null || fail "shell syntax: $f"
done < <(files '*.sh')

while IFS= read -r f; do
  [ -f "$f" ] || continue
  case "$f" in *tsconfig*.json|*/.vscode/*|.vscode/*) continue ;; esac  # allow comments
  python3 -c 'import json,sys; json.load(open(sys.argv[1], encoding="utf-8-sig"))' "$f" 2>/dev/null \
    || fail "invalid JSON: $f"
done < <(files '*.json')

if [ -f project.yaml ]; then
  python3 -c 'import yaml; yaml.safe_load(open("project.yaml"))' 2>/dev/null \
    || fail "project.yaml does not parse (or PyYAML is missing)"
fi

secret_re='-----BEGIN [A-Z ]*PRIVATE KEY-----|AKIA[0-9A-Z]{16}|gh[pousr]_[A-Za-z0-9]{36}|sk-ant-[A-Za-z0-9_-]{20,}'
while IFS= read -r f; do
  [ -f "$f" ] || continue
  grep -IqE -e "$secret_re" "$f" && fail "possible secret: $f"
  [ "$(wc -c < "$f")" -gt 10485760 ] && fail "file over 10 MB: $f"
done < <(files)

# The game must be safe to sell: every art, audio or font file has a licence record.
while IFS= read -r f; do
  [ -f "$f" ] || continue
  case "${f,,}" in
    *.png|*.jpg|*.jpeg|*.webp|*.svg|*.glb|*.gltf|*.fbx|*.obj|*.blend|*.wav|*.mp3|*.ogg|*.ttf|*.otf|*.exr|*.hdr|*.tga|*.psd) ;;
    *) continue ;;
  esac
  grep -qF -- "\`$f\`" assets/LICENSES.md 2>/dev/null || fail "no licence record in assets/LICENSES.md: $f"
done < <(files 'assets' 'Assets' 'src')

# Engine checks start on their own when the project file appears.
while IFS= read -r godot_file; do
  dir=$(dirname "$godot_file")
  if ! command -v godot >/dev/null; then fail "godot is not installed, cannot check $dir"; continue; fi
  log=$(mktemp)
  godot --headless --path "$dir" --import >"$log" 2>&1 || fail "godot import failed: $dir"
  if grep -q '^run/main_scene=' "$godot_file"; then  # a project without a main scene cannot boot
    godot --headless --path "$dir" --quit-after 5 >>"$log" 2>&1 || fail "godot boot failed: $dir"
  fi
  if grep -E 'SCRIPT ERROR|Parse Error' "$log"; then fail "godot script errors: $dir"; fi
  if [ -f "$dir/tests/run_tests.gd" ]; then
    (cd "$dir" && godot --headless --path . -s res://tests/run_tests.gd) >"$log" 2>&1 \
      || fail "godot tests failed: $dir"
    cat "$log"
    if grep -qE 'SCRIPT ERROR|Parse Error' "$log"; then fail "godot script errors in tests: $dir"; fi
  elif [ -d "$dir/addons/gdUnit4" ]; then
    (cd "$dir" && godot --headless -s -d --remote-debug tcp://127.0.0.1:0 \
      res://addons/gdUnit4/bin/GdUnitCmdTool.gd -a res://tests --ignoreHeadlessMode) \
      || fail "gdUnit4 tests failed: $dir"
  elif [ -n "$(files "$dir/tests" | grep '\.gd$')" ]; then
    fail "tests exist but addons/gdUnit4 is missing: $dir"
  fi
  rm -f "$log"
done < <(files | grep -E '(^|/)project\.godot$' | grep -vE '^(\.claude|prototypes)/')

while IFS= read -r pkg; do
  dir=$(dirname "$pkg")
  (
    cd "$dir" || exit 1
    if [ -f package-lock.json ]; then npm ci; else npm install --no-package-lock; fi &&
    npm run build --if-present && npm test
  ) || fail "npm build or test failed: $dir"
done < <(files | grep -E '(^|/)package\.json$' | grep -vE '^(\.claude|prototypes)/|node_modules/')

if [ ${#fails[@]} -gt 0 ]; then
  printf 'FAIL: %s\n' "${fails[@]}"
  exit 1
fi
echo "All checks passed."
