#!/usr/bin/env bash
# tests/cc-join-publish/run.sh: ccjoin.sml under the probe-cc-join runtime (fork PR 70, the join's CC_DONE store
# into a parent whose registration was skipped). See NOTE.md.
#
# Builds: BUILDS="NAME=/path/to/bin/mpl ..." (each an MPL with the probe merged in), e.g.
#   d02=variants/probe-ccj-d02/build/bin/mpl  acq=variants/probe-ccj-acq/build/bin/mpl  rel=variants/probe-ccj-rel/build/bin/mpl
# DEBUG=1 adds NAME-dbg for each (-debug-runtime true).
# Modes (MODES, default "off same other uaf"):
#   off    the probe off (no MPL_CCJ_*): the program must be right
#   otheroff  ccjoin other with the probe off (the control for other and uaf)
#   same   MPL_CCJ_DEPTH=1: main's own writes after the join push onto the parent's list
#   other  MPL_CCJ_DEPTH=2 MPL_CCJ_WANT=other: an entangled sibling on another processor pushes
#   uaf    as other, MPL_CCJ_UAF=1: that push waits after its NULL test until the merge frees the list
# SEGVBT: a C file linked in for a backtrace on a crash (mpl-evidence's common/segvbt.c).
# Settings: RUNS (5 per build and mode), PROCS (4), N (1000), D (6), K (20000), HOLD_MS (3000), TLIM (60 s;
# TLIM_DBG for -dbg builds, default 3 x TLIM).
# Output: out/runs.tsv, out/runs/*.txt, and a table (./run.sh table prints it again).
# On a machine with the heavy-run queue, submit the whole script as one job; this script doesn't call it.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
O=${OUT:-out}; case $O in /*) ;; *) O=$HERE/$O;; esac
BIN=$O/bin; RD=$O/runs; mkdir -p "$BIN" "$RD"
TSV=$O/runs.tsv
RUNS=${RUNS:-5}; PROCS=${PROCS:-4}; N=${N:-1000}; D=${D:-6}; K=${K:-20000}
HOLD_MS=${HOLD_MS:-3000}; TLIM=${TLIM:-60}
read -r -a MODE_LIST <<< "${MODES:-off otheroff same other uaf}"
read -r -a BUILD_LIST <<< "${BUILDS:-}"
HDR="build mode i outcome exit secs skipped forced joins pushes other freed timeouts uafwaits verdict"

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
  (cd "$HERE" && "$m" "$@" -output "$BIN/ccjoin.$b" ccjoin.mlb ${SEGVBT:+"$SEGVBT"}) > "$O/compile.$b.log" 2>&1 \
    || { echo "COMPILE FAILED: $b ($O/compile.$b.log)"; exit 1; }
}

field() { sed -nE "s/.*ccj-probe: depth .* $1 ([0-9]+).*/\1/p" "$2" | head -1; }

one() {  # one BUILD MODE I
  local b=$1 mode=$2 i=$3 f=$RD/$1.$2.$3.txt prog=same opts=() envs=()
  case $mode in
    off)   ;;
    otheroff) prog=other; opts=(min-collection-depth 3) ;;
    same)  envs=(MPL_CCJ_DEPTH=1) ;;
    other) prog=other; opts=(min-collection-depth 3); envs=(MPL_CCJ_DEPTH=2 MPL_CCJ_WANT=other) ;;
    uaf)   prog=other; opts=(min-collection-depth 3); envs=(MPL_CCJ_DEPTH=2 MPL_CCJ_WANT=other MPL_CCJ_UAF=1) ;;
  esac
  local t0=$SECONDS st="" rc lim=$TLIM
  case $b in *-dbg) lim=${TLIM_DBG:-$((3 * TLIM))};; esac
  env ${envs[@]+"${envs[@]}"} MPL_CCJ_HOLD_MS=$HOLD_MS "$BIN/ccjoin.$b" @mpl procs "$PROCS" ${opts[@]+"${opts[@]}"} -- \
    $prog "$N" "$D" "$K" > "$f" 2>&1 < /dev/null &
  local pid=$!
  [ -n "${LOCK__HELD:-}" ] && lock_add_pid $pid
  while kill -0 $pid 2>/dev/null; do
    sleep 0.2
    if (( SECONDS - t0 >= lim )); then kill -9 $pid 2>/dev/null; st=HUNG; break; fi
  done
  wait $pid; rc=$?
  local out
  if [ -n "$st" ]; then out=$st
  elif grep -a -q 'Assertion failed' "$f"; then
    out="assert:$(grep -a -m1 'Assertion failed' "$f" | sed -E 's/.*function ([^,]*), file ([^,]*), line ([0-9]+).*/\1@\2:\3/')"
  elif [ $rc -gt 128 ]; then out=$(signame $((rc-128)))
  elif [ $rc -ne 0 ]; then out=exit$rc
  elif ! grep -a -q '^end$' "$f" || ! grep -a -q ' wrong 0' "$f"; then out=wrong
  else out=right; fi
  local sk=$(field skipped "$f") fo=$(field forced "$f") jo=$(field joins "$f") pu=$(field pushes "$f")
  local ot=$(field other "$f") fr=$(field freed "$f") to=$(field timeouts "$f") uw=$(field uafwaits "$f")
  # verdict: was the path forced as meant? (a crash prints no counts; the uaf wait prints its own line)
  local v=- fr1=no
  grep -a -q 'ccj-probe: uaf push resumes, list freed 1' "$f" && fr1=yes
  case $mode in
    same)  [ "${jo:-0}" -ge 1 ] && [ "${pu:-0}" -ge 1 ] && [ "${to:-1}" -eq 0 ] && v=hit || v=miss ;;
    other) [ "${ot:-0}" -ge 1 ] && [ "${to:-1}" -eq 0 ] && v=hit || v=miss ;;
    uaf)   case $out:$fr1 in
             SIG*:yes) v=crash-after-free;; SIG*:no) v=crash-other;; *:yes) v=freed-nocrash;; *) v=miss;;
           esac ;;
  esac
  [ -f "$TSV" ] && { awk -F'\t' -v t="$b.$mode.$i" '($1"."$2"."$3) != t' "$TSV" > "$TSV.tmp"; mv "$TSV.tmp" "$TSV"; }
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$b" "$mode" "$i" "$out" "$rc" \
    $((SECONDS - t0)) "${sk:--}" "${fo:--}" "${jo:--}" "${pu:--}" "${ot:--}" "${fr:--}" "${to:--}" "${uw:--}" "$v" >> "$TSV"
  printf '%-8s %-5s #%s %-10s %3ss  joins %s pushes %s other %s freed %s timeouts %s  %s\n' \
    "$b" "$mode" "$i" "$out" $((SECONDS - t0)) "${jo:--}" "${pu:--}" "${ot:--}" "${fr:--}" "${to:--}" "$v"
}

echo "== $(date '+%Y-%m-%d %H:%M') builds: ${BUILD_LIST[*]}; modes: ${MODE_LIST[*]}; runs $RUNS, procs $PROCS, n $N, d $D, k $K, hold $HOLD_MS ms, limit $TLIM s"
NAMES=()
for spec in "${BUILD_LIST[@]}"; do
  name=${spec%%=*}; m=${spec#*=}
  compile "$name" "$m"; NAMES+=("$name")
  if [ "${DEBUG:-0}" = 1 ]; then compile "$name-dbg" "$m" -debug-runtime true; NAMES+=("$name-dbg"); fi
done
# Builds alternate one run at a time.
for i in $(seq 1 "$RUNS"); do
  for mode in "${MODE_LIST[@]}"; do
    for b in "${NAMES[@]}"; do one "$b" "$mode" "$i"; done
  done
done
table
