#!/usr/bin/env bash
# run.sh — the referee. Every implementation, every program, byte for byte.
set -u
cd "$(dirname "$0")"
STRICT="${1:-}"   # --strict: a missing language is a failure, not a skip

fail=0
checked=0

# each entry is "label:command"
IMPLS=(
  "c:./bin/vm"
  "python:python3 vm.py"
  "javascript:node vm.js"
  "typescript:node build/vm.js"
  "bash:bash vm.sh"
  "ruby:ruby vm.rb"
)

for entry in "${IMPLS[@]}"; do
  label="${entry%%:*}"
  cmd="${entry#*:}"
  if ! command -v "${cmd%% *}" >/dev/null 2>&1; then
    echo "skip  $label (not installed)"
    if [ "$STRICT" = "--strict" ]; then fail=$((fail + 1)); fi
    continue
  fi
  for f in programs/*.vm; do
    name="$(basename "$f" .vm)"
    out="$($cmd "$f" 2>/dev/null)"
    code=$?
    checked=$((checked + 1))
    case "$name" in
      error-*)
        if [ "$code" -ne 2 ]; then
          echo "FAIL  $label $name — exit $code, expected 2"
          fail=$((fail + 1))
        fi
        ;;
      *)
        if [ "$code" -ne 0 ]; then
          echo "FAIL  $label $name — exit $code"
          fail=$((fail + 1))
        elif [ "$out" != "$(cat "expected/$name.out")" ]; then
          echo "FAIL  $label $name — output differs"
          echo "        got:      $(echo "$out" | tr '\n' ' ')"
          echo "        expected: $(tr '\n' ' ' < "expected/$name.out")"
          fail=$((fail + 1))
        fi
        ;;
    esac
  done
  echo "ok    $label"
done

echo
if [ "$fail" -eq 0 ]; then
  echo "all $checked runs agree"
else
  echo "$fail of $checked runs disagree"
fi
exit $((fail > 0))
