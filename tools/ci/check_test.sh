#!/usr/bin/env bash
# Tests for check.sh: each case builds a small repo and checks the exit code.
set -u
check="$(cd "$(dirname "$0")" && pwd)/check.sh"
bad=0
run() { # name, expected exit, setup command
  d=$(mktemp -d)
  git -C "$d" init -q
  (cd "$d" && eval "$3")
  bash "$check" "$d" >/dev/null 2>&1
  got=$?
  [ "$got" = "$2" ] && echo "ok   $1" || { echo "FAIL $1: exit $got, expected $2"; bad=1; }
  rm -r "$d"
}
run "empty repo passes"        0 'true'
run "bad JSON fails"           1 'echo "{" > a.json'
run "bad shell fails"          1 'echo "if" > a.sh'
run "bad project.yaml fails"   1 'echo "a: [" > project.yaml'
run "secret fails"             1 'printf "AKIA%s\n" ABCDEFGHIJKLMNOP > a.txt'
run "unrecorded asset fails"   1 'mkdir assets; echo x > assets/a.png'
run "recorded asset passes"    0 'mkdir assets; echo x > assets/a.png; echo "- \`assets/a.png\`: own work" > assets/LICENSES.md'
run "large file fails"         1 'head -c 11000000 /dev/zero > big.bin'
run "failing npm test fails"   1 'echo "{\"scripts\":{\"test\":\"exit 1\"}}" > package.json'
run "passing npm test passes"  0 'echo "{\"scripts\":{\"test\":\"exit 0\"}}" > package.json; echo node_modules/ > .gitignore'
run "godot errors are not silent" 1 'touch project.godot; mkdir tests; echo x > tests/t.gd'
exit $bad
