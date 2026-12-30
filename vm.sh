#!/usr/bin/env bash
# samevm in bash — arrays and arithmetic only.
MEM_SIZE=64
PROG="${1:-}"

die() { echo "error: $1" >&2; exit 2; }

[ -n "$PROG" ] || die "usage: vm.sh <program>"
[ -f "$PROG" ] || die "cannot open program"

declare -a OPS=() ARGS=()
declare -A LABELS=()
n=0

while IFS= read -r raw || [ -n "$raw" ]; do
  line="${raw%%#*}"
  line="${line#"${line%%[![:space:]]*}"}"
  line="${line%"${line##*[![:space:]]}"}"
  [ -z "$line" ] && continue
  if [ "${line: -1}" = ":" ]; then
    LABELS["${line%:}"]=$n
    continue
  fi
  op="${line%%[[:space:]]*}"
  arg=""
  case "$line" in
    *[[:space:]]*) arg="${line#*[[:space:]]}"; arg="${arg#"${arg%%[![:space:]]*}"}" ;;
  esac
  OPS[$n]="${op^^}"
  ARGS[$n]="$arg"
  n=$((n + 1))
done < "$PROG"

declare -a ST=()
sp=0
declare -a MEM=()
for ((i = 0; i < MEM_SIZE; i++)); do MEM[$i]=0; done

push() { ST[$sp]=$1; sp=$((sp + 1)); }
pop() { [ "$sp" -le 0 ] && die "stack underflow"; sp=$((sp - 1)); POPPED=${ST[$sp]}; }

addr() {
  [[ "$1" =~ ^-?[0-9]+$ ]] || die "bad address"
  [ "$1" -lt 0 ] || [ "$1" -ge "$MEM_SIZE" ] && die "address out of range"
  ADDR=$1
}

label() {
  [ -n "${LABELS[$1]+x}" ] || die "unknown label"
  TARGET=${LABELS[$1]}
}

pc=0
while [ "$pc" -lt "$n" ]; do
  op="${OPS[$pc]}"
  arg="${ARGS[$pc]}"
  pc=$((pc + 1))

  case "$op" in
    PUSH)
      [[ "$arg" =~ ^-?[0-9]+$ ]] || die "bad number"
      push "$arg" ;;
    LOAD) addr "$arg"; push "${MEM[$ADDR]}" ;;
    STORE) addr "$arg"; pop; MEM[$ADDR]=$POPPED ;;
    ADD) pop; b=$POPPED; pop; a=$POPPED; push $((a + b)) ;;
    SUB) pop; b=$POPPED; pop; a=$POPPED; push $((a - b)) ;;
    MUL) pop; b=$POPPED; pop; a=$POPPED; push $((a * b)) ;;
    DIV) pop; b=$POPPED; pop; a=$POPPED; [ "$b" -eq 0 ] && die "division by zero"; push $((a / b)) ;;
    MOD) pop; b=$POPPED; pop; a=$POPPED; [ "$b" -eq 0 ] && die "division by zero"; push $((a % b)) ;;
    DUP) pop; v=$POPPED; push "$v"; push "$v" ;;
    DROP) pop ;;
    SWAP) pop; b=$POPPED; pop; a=$POPPED; push "$b"; push "$a" ;;
    JMP) label "$arg"; pc=$TARGET ;;
    JZ) pop; [ "$POPPED" -eq 0 ] && { label "$arg"; pc=$TARGET; } ;;
    JNZ) pop; [ "$POPPED" -ne 0 ] && { label "$arg"; pc=$TARGET; } ;;
    JLT) pop; b=$POPPED; pop; a=$POPPED; [ "$a" -lt "$b" ] && { label "$arg"; pc=$TARGET; } ;;
    PRINT) pop; echo "$POPPED" ;;
    HALT) break ;;
    *) die "unknown opcode $op" ;;
  esac
done
exit 0
