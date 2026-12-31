#!/usr/bin/env bash
# Builds the terrain mesher in native/ (ADR-0003).
# Usage: bash tools/build_native.sh [linux|windows]
# Needs a C++ compiler and scons (pip install scons). Windows from Linux needs mingw-w64.
# GODOT can name the Godot 4.8 program. SCONS can name scons.
set -euo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd)
platform=${1:-linux}
godot=${GODOT:-$(command -v godot || find "$repo/.." -maxdepth 2 -type f -name 'Godot_v4.8*linux.x86_64' 2>/dev/null | head -n1)}
[ -n "$godot" ] || { echo "build: Godot not found. Set GODOT=/path/to/godot" >&2; exit 2; }
godot=$(realpath "$(command -v "$godot")")
scons=${SCONS:-$(command -v scons || true)}
[ -n "$scons" ] || { echo "build: scons not found. Run: pip install scons" >&2; exit 2; }
cd "$repo/native"
# A fixed commit of the C++ bindings, so every computer builds the same code.
commit=7d69bf214ce5f4bd2a75ce9047f606bdd536e679
if [ ! -d godot-cpp ]; then
  git init -q godot-cpp
  git -C godot-cpp remote add origin https://github.com/godotengine/godot-cpp.git
fi
if [ "$(git -C godot-cpp rev-parse -q --verify HEAD || true)" != "$commit" ]; then
  git -C godot-cpp fetch -q --depth 1 origin "$commit"
  git -C godot-cpp checkout -q FETCH_HEAD
fi
# The bindings must match the engine that loads the library.
"$godot" --headless --dump-extension-api >/dev/null
"$scons" -Q -j"$(nproc)" platform="$platform" target=template_release arch=x86_64 \
  custom_api_file="$PWD/extension_api.json"
echo "build: done"
