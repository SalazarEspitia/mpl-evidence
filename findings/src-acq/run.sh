#!/usr/bin/env bash
# Issue 287 on upstream main 41dbc1ad9 (build up-41db), and fork PR 52's fix (fix-src-acq-window a925ba3fe, that main
# merged in; build p52-a925): srcacq (the issue's program) with entanglement detection. Builds alternate.
#   group A   the issue's runs: an entangled read of an object in a concurrent task's heap while that task collects;
#             release at procs 2, 4 and 8 (RUNS each), "arr 10 5000 700 1000 1 8 0 0", and the debug runtime at
#             procs 2 (DRUNS), "arr 5 2000 700 1000 1 8 0 0" (its assertions: CHUNK_MAGIC, numSuspects)
#   control   the same with r in the parent's heap (a down-pointer, DOWN 1): right on every run
#   p52nts    (Linux only) the fix with srcacq's C compiled with -cc-opt -fno-tree-sink: GCC's -ftree-sink moves
#             the read barrier's inlined header test ahead of the field's load, so a read can skip the barrier (the
#             fast-path order, not this fix's window); on x86-64 the fix's default build fails some runs at procs 8
# Right = the program prints "srcacq ... ok". Arguments (see srcacq.sml): MODE ROUNDS ITERS G1 G2 FORCE W CAS DOWN.
# Usage: ./run.sh    Settings: RUNS (5), DRUNS (3), CRUNS (3), MPL_UP_41DB and MPL_P52_A925 (existing compilers), and those
# of common/lib.sh.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
RUNS=${RUNS:-5}
DRUNS=${DRUNS:-3}
CRUNS=${CRUNS:-3}
EV_TLIMIT=${SA_TLIMIT:-120}

ev_init src-acq "Read barrier: an entangled read of an object whose chunk was freed (issue 287)"
M=$(ev_mpl up-41db) || exit 1
F=$(ev_mpl p52-a925) || exit 1
# The program has a compare-and-swap on a pointer, which GCC 14 and later rejected before upstream PR 284 (issue 283):
# the warning is kept a warning, which changes nothing in the generated code.
CC=(-cc-opt -Wno-error=incompatible-pointer-types)
ev_compile "$M" srcacq "$HERE/srcacq.mlb" -detect-entanglement true "${CC[@]}" || exit 1
ev_compile "$M" srcacq.dbg "$HERE/srcacq.mlb" -detect-entanglement true -debug true "${CC[@]}" || exit 1
ev_compile "$F" srcacq.p52 "$HERE/srcacq.mlb" -detect-entanglement true "${CC[@]}" || exit 1
ev_compile "$F" srcacq.p52.dbg "$HERE/srcacq.mlb" -detect-entanglement true -debug true "${CC[@]}" || exit 1
SIDES="main p52"
if [ "$(uname -s)" = Linux ]; then
  ev_compile "$F" srcacq.p52nts "$HERE/srcacq.mlb" -detect-entanglement true "${CC[@]}" -cc-opt -fno-tree-sink || exit 1
  SIDES="main p52 p52nts"
fi
bin() { case $1 in main) echo "$EV_O/bin/srcacq${2:-}" ;; *) echo "$EV_O/bin/srcacq.$1${2:-}" ;; esac; }
OK='^srcacq .* ok$'
A="arr 10 5000 700 1000 1 8 0 0"; D="arr 5 2000 700 1000 1 8 0 0"; K="arr 10 5000 700 1000 1 8 0 1"
for i in $(seq 1 "$RUNS"); do
  for p in 2 4 8; do for b in $SIDES; do
    ev_run "group A, release: $b, procs $p" "$OK" "$(bin $b)" @mpl procs "$p" -- $A; done; done
done
for i in $(seq 1 "$CRUNS"); do
  for p in 4 8; do for b in main p52; do
    ev_run "control (r in the parent's heap): $b, procs $p" "$OK" "$(bin $b)" @mpl procs "$p" -- $K; done; done
done
EV_TLIMIT=${SA_DTLIMIT:-240}
for i in $(seq 1 "$DRUNS"); do for b in main p52; do
  ev_run "group A, debug runtime: $b, procs 2" "$OK" "$(bin $b .dbg)" @mpl procs 2 -- $D; done; done
for p in 2 4 8; do
  ev_row "group A, release: main, procs $p" "fails: crashes, Fail: Sequence.length or WRONG (Linux 48 of 50 runs, macOS 7 of 9)"
  ev_row "group A, release: p52, procs $p" "right (x86-64: some runs WRONG at procs 8, the fast-path order)"
  case $SIDES in *p52nts*) ev_row "group A, release: p52nts, procs $p" "right (p52 with -cc-opt -fno-tree-sink)" ;; esac
done
for p in 4 8; do
  ev_row "control (r in the parent's heap): main, procs $p" "right (Linux 20 of 20, macOS 6 of 6)"
  ev_row "control (r in the parent's heap): p52, procs $p" "right"
done
ev_row "group A, debug runtime: main, procs 2" "stops at an assertion (CHUNK_MAGIC or numSuspects; Linux 4 of 4 at procs 2)"
ev_row "group A, debug runtime: p52, procs 2" "right, no assertion"
ev_note "The read happens inside the read barrier's window while the object's owner collects; the failure needs that timing, so a few runs can be right."
ev_note "Builds: main = upstream main 41dbc1ad9; p52 = fix-src-acq-window a925ba3fe (fork PR 52, main 41dbc1ad9 merged in). ../header-atomics/ runs the same program on main ad125186b, which fails as 8fc581924 does."
ev_finish
