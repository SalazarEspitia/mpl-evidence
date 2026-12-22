#!/usr/bin/env bash
# Header atomics, fork PR 54 (fix-hdr-atomics 74b860c55, on upstream main 41dbc1ad9: header loads and stores that can meet another thread's
# atomic write made atomic, relaxed or with the orders C11 needs): issue 287's program (../src-acq/'s srcacq) on
# upstream main 41dbc1ad9 (main), the branch alone (hdr) and it merged with fork PR 52 a925ba3fe (hdr52). Builds alternate.
#   group A   release at procs 2, 4 and 8 (RUNS each), "arr 10 5000 700 1000 1 8 0 0"; debug runtime at procs 2
#             (DRUNS), "arr 5 2000 700 1000 1 8 0 0"
#   control   r in the parent's heap (DOWN 1): right on every run
# The branch changes no behaviour as compiled today; this folder shows it alone fails issue 287's program as main
# does (it doesn't touch that window) and, with fork PR 52, is right.
# Settings: RUNS (5), DRUNS (2), CRUNS (2), and those of common/lib.sh.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
RUNS=${RUNS:-5}; DRUNS=${DRUNS:-2}; CRUNS=${CRUNS:-2}
EV_TLIMIT=120
ev_init header-atomics "Header atomics: issue 287's program on main, the branch, and the branch with fork PR 52"
CC=(-cc-opt -Wno-error=incompatible-pointer-types)
NAMES="main hdr hdr52"
for b in $NAMES; do
  case $b in main) r=up-41db ;; hdr) r=hdr-74b8 ;; *) r=hdr52-74b8 ;; esac   # the names in common/refs.sh
  m=$(ev_mpl $r) || exit 1
  ev_compile "$m" "srcacq.$b" "$HERE/../src-acq/srcacq.mlb" -detect-entanglement true "${CC[@]}" || exit 1
  ev_compile "$m" "srcacq.$b.dbg" "$HERE/../src-acq/srcacq.mlb" -detect-entanglement true -debug true "${CC[@]}" || exit 1
done
# the x86-64 WRONG runs of fork PR 52's code are the read barrier's fast-path skip in GCC's code (-ftree-sink moves the
# header test ahead of the barrier; see ../src-acq/): hdr52 also built with -fno-tree-sink
m=$(ev_mpl hdr52-74b8) || exit 1
ev_compile "$m" "srcacq.hdr52nts" "$HERE/../src-acq/srcacq.mlb" -detect-entanglement true "${CC[@]}" -cc-opt -fno-tree-sink || exit 1
OK='^srcacq .* ok$'
A="arr 10 5000 700 1000 1 8 0 0"; D="arr 5 2000 700 1000 1 8 0 0"; K="arr 10 5000 700 1000 1 8 0 1"
for i in $(seq 1 "$RUNS"); do for p in 2 4 8; do for b in $NAMES hdr52nts; do
  ev_run "group A, release: $b, procs $p" "$OK" "$EV_O/bin/srcacq.$b" @mpl procs "$p" -- $A; done; done; done
for i in $(seq 1 "$CRUNS"); do for p in 4 8; do for b in $NAMES; do
  ev_run "control (r in the parent's heap): $b, procs $p" "$OK" "$EV_O/bin/srcacq.$b" @mpl procs "$p" -- $K; done; done; done
EV_TLIMIT=240
for i in $(seq 1 "$DRUNS"); do for b in $NAMES; do
  ev_run "group A, debug runtime: $b, procs 2" "$OK" "$EV_O/bin/srcacq.$b.dbg" @mpl procs 2 -- $D; done; done
for p in 2 4 8; do
  ev_row "group A, release: main, procs $p" "fails some runs (287's window)"
  ev_row "group A, release: hdr, procs $p" "fails some runs, as main (the branch doesn't touch the window)"
  ev_row "group A, release: hdr52, procs $p" "right (x86-64: some runs wrong, GCC's fast-path reordering)"
  ev_row "group A, release: hdr52nts, procs $p" "right (hdr52 with -cc-opt -fno-tree-sink)"
done
for p in 4 8; do for b in $NAMES; do ev_row "control (r in the parent's heap): $b, procs $p" "right"; done; done
for b in $NAMES; do ev_row "group A, debug runtime: $b, procs 2" "$( [ $b = hdr52 ] && echo 'right (x86-64: a wrong run, as in release)' || echo 'stops at an assertion in some runs')"; done
ev_note "Builds: main = upstream 41dbc1ad9; hdr = fix-hdr-atomics 74b860c55 (fork PR 54, eight commits on 41dbc1ad9); hdr52 = it merged with fork PR 52's head a925ba3fe. The program is ../src-acq/srcacq.sml."
ev_finish
