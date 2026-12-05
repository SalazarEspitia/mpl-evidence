#!/usr/bin/env bash
# The write barrier's entangled branch can pin deeper than the writing thread (assign.c:217), on upstream main.
#   wb217    with the debug runtime: the assertion at hierarchical-heap.c:572
#   wb217b   release runtime: "write" (with the store) crashes or hangs, "nowrite" (the control) is right
#   lost work  three variants of wb217b's phase 3 (lostwork/, from the owner's tests/wb270-hang): a fork right after
#            the write whose left branch collects (forkleftgc: hangs or crashes), whose right branch collects
#            (forkrightgc) or neither does (forkpure): the work is lost only when the left branch collects
# Usage: ./run.sh    Settings: RUNS (5 per row; the debug row runs 3), LRUNS (3 per lost-work row), PROCS (4), the
# lost-work time limit LW_TLIMIT (20 s: a right run takes 0.5-2 s, a lost join hangs), MPL or MPL_MAIN (an existing
# compiler built from upstream main), and those of common/lib.sh.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
RUNS=${RUNS:-5}
DRUNS=${DRUNS:-3}
PROCS=${PROCS:-4}
EV_TLIMIT=${WB_TLIMIT:-60}

ev_init write-barrier-depth "Write barrier: an unpin depth deeper than the writing thread (upstream main)"
MAIN=$(ev_mpl main single) || exit 1
ev_compile "$MAIN" wb217.dbg "$HERE/wb217.mlb" -debug-runtime true || exit 1
ev_compile "$MAIN" wb217b "$HERE/wb217b.mlb" || exit 1
for v in forkleftgc forkrightgc forkpure; do ev_compile "$MAIN" "$v" "$HERE/lostwork/$v.mlb" || exit 1; done
LRUNS=${LRUNS:-3}

OKB='wrong sums 0, list still sums right: true'
for i in $(seq 1 "$DRUNS"); do ev_run "wb217, debug runtime" '^end$' "$EV_O/bin/wb217.dbg" @mpl procs "$PROCS" --; done
for i in $(seq 1 "$RUNS"); do
  ev_run "wb217b nowrite, release (control)" "$OKB" "$EV_O/bin/wb217b" @mpl procs "$PROCS" -- nowrite
  ev_run "wb217b write, release" "$OKB" "$EV_O/bin/wb217b" @mpl procs "$PROCS" -- write
done
EV_TLIMIT=${LW_TLIMIT:-20}
for i in $(seq 1 "$LRUNS"); do
  ev_run "lost work: forkleftgc, release (the left branch collects)" '^end$' "$EV_O/bin/forkleftgc" @mpl procs "$PROCS" --
  ev_run "lost work: forkrightgc, release (the right branch collects)" '^end$' "$EV_O/bin/forkrightgc" @mpl procs "$PROCS" --
  ev_run "lost work: forkpure, release (no collection in the fork)" '^end$' "$EV_O/bin/forkpure" @mpl procs "$PROCS" --
done
ev_row "wb217, debug runtime" "every run stops on the assertion \`depth <= thread->currentDepth\` (macOS arm64: 3 of 3)"
ev_row "wb217b nowrite, release (control)" "all right (macOS arm64: 5 of 5)"
ev_row "wb217b write, release" "crashes or hangs (macOS arm64: 5 of 5 SIGSEGV)"
ev_row "lost work: forkleftgc, release (the left branch collects)" "hangs (the join never comes) or crashes: macOS 13 of 13 (12 hung, 1 SIGSEGV), Linux 5 of 5 hung"
ev_row "lost work: forkrightgc, release (the right branch collects)" "all right (macOS 13 of 13, Linux 3 of 3)"
ev_row "lost work: forkpure, release (no collection in the fork)" "all right (macOS 13 of 13, Linux 3 of 3)"
missed=$(cat "$EV_O"/runs/*.txt | grep -a -c 'timeout (' || true)
ev_note "procs $PROCS. The programs need one particular steal (task W must run beside task T); runs that printed a timeout instead, so did not reach the situation: $missed."
ev_note "lost work: phases 1-2 of wb217b with the write, then one fork whose branches spin 1.5 s with Time.now (it allocates, so that branch's processor collects) or count (no allocation); $LRUNS runs each, limit ${LW_TLIMIT:-20} s. Right: the program reaches its end."
ev_finish
