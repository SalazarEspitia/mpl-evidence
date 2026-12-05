#!/usr/bin/env bash
# Issue 287 on upstream main 8fc581924 (build m8fc): srcacq (the issue's program) with entanglement detection.
#   group A   the issue's runs: an entangled read of an object in a concurrent task's heap while that task collects;
#             release at procs 2, 4 and 8 (RUNS each), "arr 10 5000 700 1000 1 8 0 0", and the debug runtime at
#             procs 2 (DRUNS), "arr 5 2000 700 1000 1 8 0 0" (its assertions: CHUNK_MAGIC, numSuspects)
#   control   the same with r in the parent's heap (a down-pointer, DOWN 1): right on every run
# Right = the program prints "srcacq ... ok". Arguments (see srcacq.sml): MODE ROUNDS ITERS G1 G2 FORCE W CAS DOWN.
# Usage: ./run.sh    Settings: RUNS (5), DRUNS (3), CRUNS (3), MPL_M8FC (an existing compiler), and those of
# common/lib.sh.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
RUNS=${RUNS:-5}
DRUNS=${DRUNS:-3}
CRUNS=${CRUNS:-3}
EV_TLIMIT=${SA_TLIMIT:-120}

ev_init src-acq "Read barrier: an entangled read of an object whose chunk was freed (issue 287)"
M=$(ev_mpl m8fc) || exit 1
# The program has a compare-and-swap on a pointer, which GCC 14 and later reject on main 8fc581924 (issue 283; upstream
# PR 284 fixes it): the warning is kept a warning, which changes nothing in the generated code.
CC=(-cc-opt -Wno-error=incompatible-pointer-types)
ev_compile "$M" srcacq "$HERE/srcacq.mlb" -detect-entanglement true "${CC[@]}" || exit 1
ev_compile "$M" srcacq.dbg "$HERE/srcacq.mlb" -detect-entanglement true -debug true "${CC[@]}" || exit 1
OK='^srcacq .* ok$'
A="arr 10 5000 700 1000 1 8 0 0"; D="arr 5 2000 700 1000 1 8 0 0"; K="arr 10 5000 700 1000 1 8 0 1"
for i in $(seq 1 "$RUNS"); do
  for p in 2 4 8; do ev_run "group A, release: main, procs $p" "$OK" "$EV_O/bin/srcacq" @mpl procs "$p" -- $A; done
done
for i in $(seq 1 "$CRUNS"); do
  for p in 4 8; do ev_run "control (r in the parent's heap): main, procs $p" "$OK" "$EV_O/bin/srcacq" @mpl procs "$p" -- $K; done
done
EV_TLIMIT=${SA_DTLIMIT:-240}
for i in $(seq 1 "$DRUNS"); do ev_run "group A, debug runtime: main, procs 2" "$OK" "$EV_O/bin/srcacq.dbg" @mpl procs 2 -- $D; done
for p in 2 4 8; do ev_row "group A, release: main, procs $p" "fails: crashes, Fail: Sequence.length or WRONG (Linux 48 of 50 runs, macOS 7 of 9)"; done
for p in 4 8; do ev_row "control (r in the parent's heap): main, procs $p" "right (Linux 20 of 20, macOS 6 of 6)"; done
ev_row "group A, debug runtime: main, procs 2" "stops at an assertion (CHUNK_MAGIC or numSuspects; Linux 4 of 4 at procs 2)"
ev_note "The read happens inside the read barrier's window while the object's owner collects; the failure needs that timing, so a few runs can be right."
ev_finish
