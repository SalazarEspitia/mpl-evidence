#!/usr/bin/env bash
# Issue 286 on upstream main 8fc581924 (build m8fc) and with fork PR 46's fix
# (build w286). wnull2 (the issue's program) at procs PROCS (4): with the debug runtime (-debug true, detection on by
# default) main's write barrier passes NULL to traverseAndCheck and crashes; the fix is right. Release runs are a
# control (the call is debug-only). Then the link check: -debug true -detect-entanglement false (main doesn't link).
# Usage: ./run.sh    Settings: RUNS (3), PROCS (4), MPL_M8FC and MPL_W286 (existing compilers), and those of
# common/lib.sh.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
RUNS=${RUNS:-3}
PROCS=${PROCS:-4}
EV_TLIMIT=${WN_TLIMIT:-120}

ev_init write-barrier-null "Debug write barrier: NULL passed to traverseAndCheck (issue 286)"
OK=' ok entanglements [1-9]'   # debug: right, and the barrier's last branch was reached
OKR=' bad 0 ok'                 # release (control): right; it may record no entanglement
for b in m8fc w286; do
  n=main; [ "$b" = w286 ] && n=fix
  M=$(ev_mpl "$b") || exit 1
  ev_compile "$M" "wnull2.dbg.$b" "$HERE/wnull2.mlb" -debug true || exit 1
  ev_compile "$M" "wnull2.$b" "$HERE/wnull2.mlb" || exit 1
  for i in $(seq 1 "$RUNS"); do
    ev_run "$n: wnull2, debug runtime" "$OK" "$EV_O/bin/wnull2.dbg.$b" @mpl procs "$PROCS" -- 20000 10
    ev_run "$n: wnull2, release" "$OKR" "$EV_O/bin/wnull2.$b" @mpl procs "$PROCS" -- 20000 10
  done
  # the link check: a compile only, no program run
  log=$EV_O/link.$b.txt
  EV_LOCKED=0 EV_CWD=$HERE ev_exec "$log" "$M" -debug true -detect-entanglement false -output "$EV_O/bin/wnull2.nodet.$b" wnull2.mlb
  if [ "$EV_STATUS" = exit ] && [ "$EV_RC" = 0 ]; then res="links"
  else res="fails (rc $EV_RC): $(grep -a -m1 -i -E 'undefined (reference|symbol)' "$log" | sed -E 's/^.*(undefined)/\1/I' | cut -c1-80)"; fi
  ev_row_text "$n: link, -debug true -detect-entanglement false" "$res" "main: fails (traverseAndCheck undefined); the fix: links"
done
for n in main fix; do
  ev_row "$n: wnull2, debug runtime" "main: SIGSEGV (macOS 3 of 3); the fix: right (macOS 3 of 3)"
  ev_row "$n: wnull2, release" "right (control; the call is debug-only)"
done
ev_note "wnull2 20000 10, procs $PROCS; right = bad 0, and with the debug runtime at least one entanglement (the barrier's last branch was reached)."
ev_finish
