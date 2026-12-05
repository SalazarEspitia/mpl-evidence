#!/usr/bin/env bash
# The debug runtime's frontier invariant checked against the request the runtime last guaranteed (upstream PR 252,
# issue 213). The pair as merged: upstream main before the PR (73c55d122, "before") and the PR's merge commit
# (64a1816ec, "after"), and upstream main ("main"; the weekly watch puts upstream main's head there).
#   stale-bytes-needed.sml compiled with -debug-runtime true, at procs 4: IntInf results of a few KB (each fits
#   in a block) in both branches of a par. Before the PR, a thread's bytesNeeded kept an older, larger request
#   after a runtime call that guaranteed less (a join), and invariantForMutatorFrontier failed.
# Usage: ./run.sh    Settings: SIDES ("before after main"; "main" alone is the watch's), RUNS (10 per row), BN_N
# (the factorial: 3000 on 16 KB pages or larger, else 1000, so each result fits in a block, as repro/run.sh),
# MPL_UP_73C5, MPL_UP_64A1, MPL_MAIN (existing compilers), and those of common/lib.sh.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
SIDES=${SIDES:-before after main}
RUNS=${RUNS:-10}
PAGE=$(getconf PAGESIZE 2>/dev/null || echo 4096)
if [ -z "${BN_N:-}" ]; then if [ "$PAGE" -ge 16384 ]; then BN_N=3000; else BN_N=1000; fi; fi
if [ -z "${PROCS:-}" ]; then if [ "$(ev_cores)" -ge 4 ]; then PROCS=4; else PROCS=3; fi; fi
build_of() { case $1 in before) echo up-73c5 ;; after) echo up-64a1 ;; main) echo main ;; *) return 1 ;; esac; }

ev_init stale-bytes-needed "The frontier invariant and a stale bytesNeeded, debug runtime (upstream PR 252, issue 213): before and after the merge, and main"
for s in $SIDES; do
  b=$(build_of "$s") || { ev_say "unknown side $s (before, after, main)"; exit 2; }
  M=$(ev_mpl "$b") || exit 1
  ev_compile "$M" "stale-bytes-needed.$s" "$HERE/stale-bytes-needed.mlb" -default-type int64 -debug-runtime true || exit 1
done
for s in $SIDES; do
  for i in $(seq 1 "$RUNS"); do
    ev_run "stale-bytes-needed, debug runtime, $s, procs $PROCS" '^stale-bytes-needed: ok$' "$EV_O/bin/stale-bytes-needed.$s" @mpl procs "$PROCS" -- 3 "$BN_N"
  done
  case $s in
    before) ev_row "stale-bytes-needed, debug runtime, $s, procs $PROCS" "invariantForMutatorFrontier's assertion fails in some runs, a race (Linux: 0 of 3 right; macOS: 1 of 13 right)" ;;
    *) ev_row "stale-bytes-needed, debug runtime, $s, procs $PROCS" "right in every run (Linux: 3 of 3; macOS: 10 of 10)" ;;
  esac
done
ev_note "\`stale-bytes-needed 3 $BN_N\` compiled with \`-debug-runtime true\`, at \`@mpl procs $PROCS\` (page size $PAGE: n = $BN_N, so each IntInf result fits in a block), $RUNS runs per side. Right: exit 0 and \`stale-bytes-needed: ok\`."
ev_finish
