#!/usr/bin/env bash
# Entanglement through a global ref (ge.sml): does a sibling keep cells it read through a top-level ref?
# Builds: BUILDS="NAME=/path/to/bin/mpl ..."; DEBUG=1 adds NAME-dbg (-debug-runtime true).
# Modes: MODES (default "global local noread alone"). Settings: RUNS (5), PROCS (4), N (2000 cells), C (200000 churn steps),
# R (5 rounds per run), TLIM (120 s; 3 x for -dbg).
# Output: out/runs.tsv, out/runs/*.txt, and a table (./run.sh table prints it again).
# On a machine with the heavy-run queue, submit the whole script as one job; this script doesn't call it.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
O=${OUT:-out}; case $O in /*) ;; *) O=$HERE/$O;; esac
BIN=$O/bin; RD=$O/runs; mkdir -p "$BIN" "$RD"
TSV=$O/runs.tsv
RUNS=${RUNS:-5}; PROCS=${PROCS:-4}; N=${N:-2000}; C=${C:-200000}; R=${R:-5}; TLIM=${TLIM:-120}
read -r -a MODE_LIST <<< "${MODES:-global local noread alone}"
read -r -a BUILD_LIST <<< "${BUILDS:-}"
HDR="build mode i outcome exit secs exercised wrong"

table() { { echo "$HDR" | tr ' ' '\t'; cat "$TSV"; } | column -t -s $'\t'; }
[ "${1:-}" = table ] && { table; exit 0; }
[ ${#BUILD_LIST[@]} -gt 0 ] || { echo "set BUILDS=\"NAME=/path/to/mpl ...\""; exit 2; }

# One MPL program at a time on the owner's Mac (repro/lock.sh); elsewhere no lock.
LOCK_SH=${LOCK_SH:-$HOME/Claude/mpl-gc/repro/lock.sh}
if [ -f "$LOCK_SH" ]; then
  . "$LOCK_SH"; lock_take "$HOME/Claude/mpl-gc/repro/out/.lock" wait; lock_traps; trap 'lock_release' EXIT
fi

signame() { case $1 in 6) echo SIGABRT;; 9) echo SIGKILL;; 10) echo SIGBUS;; 11) echo SIGSEGV;; *) echo "SIG$1";; esac; }

compile() {  # compile NAME MPL [flags]
  local b=$1 m=$2; shift 2
  (cd "$HERE" && "$m" "$@" -output "$BIN/ge.$b" ge.mlb ${SEGVBT:+"$SEGVBT"}) > "$O/compile.$b.log" 2>&1 \
    || { echo "COMPILE FAILED: $b ($O/compile.$b.log)"; exit 1; }
}

one() {  # one BUILD MODE I
  local b=$1 mode=$2 i=$3 f=$RD/$1.$2.$3.txt
  local t0=$SECONDS st="" rc lim=$TLIM
  case $b in *-dbg) lim=$((3 * TLIM));; esac
  "$BIN/ge.$b" @mpl procs "$PROCS" -- "$mode" "$N" "$C" "$R" > "$f" 2>&1 < /dev/null &
  local pid=$!
  [ -n "${LOCK__HELD:-}" ] && lock_add_pid $pid
  while kill -0 $pid 2>/dev/null; do
    sleep 0.2
    if (( SECONDS - t0 >= lim )); then kill -9 $pid 2>/dev/null; st=HUNG; break; fi
  done
  wait $pid; rc=$?
  local ex=$(sed -nE 's/^rounds [0-9]+ exercised ([0-9]+) wrong ([0-9]+)$/\1/p' "$f")
  local wr=$(sed -nE 's/^rounds [0-9]+ exercised ([0-9]+) wrong ([0-9]+)$/\2/p' "$f")
  local out
  if [ -n "$st" ]; then out=$st
  elif grep -a -q 'Assertion' "$f"; then out="assert:$(grep -a -m1 -o '[a-z_-]*\.c:[0-9]*' "$f" | head -1)"
  elif [ $rc -gt 128 ]; then out=$(signame $((rc-128)))
  elif [ $rc -ne 0 ]; then out=exit$rc
  elif ! grep -a -q '^end$' "$f"; then out=noend
  elif [ "${ex:-0}" -eq 0 ]; then out=not-exercised
  elif [ "${wr:-0}" -ne 0 ]; then out=WRONG
  else out=right; fi
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$b" "$mode" "$i" "$out" "$rc" $((SECONDS - t0)) "${ex:--}" "${wr:--}" >> "$TSV"
  printf '%-8s %-6s #%s %-14s %3ss  exercised %s wrong %s\n' "$b" "$mode" "$i" "$out" $((SECONDS - t0)) "${ex:--}" "${wr:--}"
}

echo "== $(date '+%Y-%m-%d %H:%M') builds: ${BUILD_LIST[*]}; modes: ${MODE_LIST[*]}; runs $RUNS, procs $PROCS, n $N, c $C, r $R, limit $TLIM s"
: > "$TSV"
NAMES=()
for spec in "${BUILD_LIST[@]}"; do
  name=${spec%%=*}; m=${spec#*=}
  compile "$name" "$m"; NAMES+=("$name")
  if [ "${DEBUG:-0}" = 1 ]; then compile "$name-dbg" "$m" -debug-runtime true; NAMES+=("$name-dbg"); fi
done
for i in $(seq 1 "$RUNS"); do
  for mode in "${MODE_LIST[@]}"; do
    for b in "${NAMES[@]}"; do one "$b" "$mode" "$i"; done
  done
done
table
