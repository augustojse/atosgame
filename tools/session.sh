#!/usr/bin/env bash
# Play through the features in a throwaway home folder, then load the save again.
set -euo pipefail
cd "$(dirname "$0")/.."
home="$(mktemp -d)"
trap 'rm -rf "$home"' EXIT
run() {
	HOME="$home" godot --headless --path . --fixed-fps 60 -s res://tools/session.gd -- "$@" 2>&1 \
		| grep -E "^(PASS|FAIL|done)|SCRIPT ERROR|at: res" | tee "$home/log"
	grep -q "^done, fails: 0" "$home/log" && ! grep -q "SCRIPT ERROR" "$home/log"
}
run --new
run --verify
