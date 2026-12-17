#!/usr/bin/env bash
# F1, a compare-and-swap reported done that wasn't: fork PR 57 (fix-cas-forwarded 4253ecfdc: fork PR 43 + fork PR 52,
# then the repair in PR 52's Assignable_casObjptr; on upstream main 1928961be) on Linux.
#   delay      lostcas-stress.sml "100 45000 10" with MPL_F1_DELAY=2000 (probe-f1-delay 882eaddf8, test only: spins
#              before each first-phase write-back, widening F1's window), on d4352 (PR 43 + PR 52, no repair) and
#              dfold (PR 57); right = 0 rounds with a claimed-lost swap and 0 with a done-refused swap
#   no delay   lostcas-stress.sml (100 rounds, n = 200,000) on main and on PR 57, release
#   287        issue 287's program (../src-acq/'s srcacq, "arr 10 5000 700 1000 1 8 0 0") on PR 57, procs 4 and 8, also
#              built with -cc-opt -fno-tree-sink (f57nts; GCC's fast-path reordering on x86-64, see ../src-acq/)
# Settings: RUNS (3), DRUNS (2), SRUNS (5), and those of common/lib.sh.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
RUNS=${RUNS:-3}; DRUNS=${DRUNS:-2}; SRUNS=${SRUNS:-5}
ev_init cas-forwarded "F1: the compare-and-swap repair (fork PR 57), with and without a delay"
CC=(-cc-opt -Wno-error=incompatible-pointer-types)
# the builds' names in the rows (main, f57, d4352, dfold) and their definitions in common/refs.sh
ref_of() { case $1 in main) echo up-1928 ;; f57) echo f57-4253 ;; dfold) echo dfold-4253 ;; *) echo "$1" ;; esac; }
for b in main f57 d4352 dfold; do
  r=$(ref_of $b)
  m=$(ev_mpl $r) || exit 1
  ev_compile "$m" "lostcas.$b" "$HERE/lostcas-stress.mlb" "${CC[@]}" || exit 1
done
m=$(ev_mpl dfold-4253) || exit 1
ev_compile "$m" "lostcas.dfold.dbg" "$HERE/lostcas-stress.mlb" -debug true "${CC[@]}" || exit 1
m=$(ev_mpl f57-4253) || exit 1
ev_compile "$m" "srcacq.f57" "$HERE/../src-acq/srcacq.mlb" -detect-entanglement true "${CC[@]}" || exit 1
# the x86-64 wrong runs of fork PR 52's code are the read barrier's fast-path skip in GCC's code (-ftree-sink moves
# the header test ahead of the barrier): f57 also built with -fno-tree-sink, as ../header-atomics/ does for hdr52
ev_compile "$m" "srcacq.f57nts" "$HERE/../src-acq/srcacq.mlb" -detect-entanglement true "${CC[@]}" -cc-opt -fno-tree-sink || exit 1
OK='^lostcas-stress.sml: 0 of [0-9]+ rounds with a claimed-lost swap, .*, 0 with a done-refused swap'
EV_TLIMIT=300
for i in $(seq 1 "$RUNS"); do for b in d4352 dfold; do
  EV_ENV="MPL_F1_DELAY=2000" ev_run "delay, release: $b, procs 4" "$OK" "$EV_O/bin/lostcas.$b" @mpl procs 4 -- 100 45000 10
done; done
for i in $(seq 1 "$DRUNS"); do
  EV_ENV="MPL_F1_DELAY=2000" ev_run "delay, debug runtime: dfold, procs 4" "$OK" "$EV_O/bin/lostcas.dfold.dbg" @mpl procs 4 -- 100 45000 10
done
for i in $(seq 1 "$RUNS"); do for b in main f57; do
  ev_run "no delay, release: $b, procs 4" "$OK" "$EV_O/bin/lostcas.$b" @mpl procs 4 --
done; done
EV_TLIMIT=120
for i in $(seq 1 "$SRUNS"); do for p in 4 8; do for b in f57 f57nts; do
  ev_run "issue 287's program, release: $b, procs $p" '^srcacq .* ok$' "$EV_O/bin/srcacq.$b" @mpl procs "$p" -- arr 10 5000 700 1000 1 8 0 0
done; done; done
ev_row "delay, release: d4352, procs 4" "wrong (rounds with a swap reported done and not done)"
ev_row "delay, release: dfold, procs 4" "right"
ev_row "delay, debug runtime: dfold, procs 4" "right"
ev_row "no delay, release: main, procs 4" "wrong in round 1 only (the lost store of issue 285, which PR 43 fixes)"
ev_row "no delay, release: f57, procs 4" "right"
for p in 4 8; do ev_row "issue 287's program, release: f57, procs $p" "right (x86-64: some runs wrong, GCC's fast-path reordering)"
  ev_row "issue 287's program, release: f57nts, procs $p" "right (f57 with -cc-opt -fno-tree-sink)"; done
ev_note "Builds: main = upstream 1928961be (up-1928); f57 = fix-cas-forwarded 4253ecfdc (f57-4253: fork PR 57, PR 43 + PR 52 with its one try + the repair, on 1928961be); d4352 = d296d4558 (PR 43 + PR 52 before the one try, no repair, on ad125186b) + probe-f1-delay 882eaddf8; dfold = 4253ecfdc + 882eaddf8 (dfold-4253). The delay probe is test only. The program's summary line ends in WRONG when any count is nonzero, and refused swaps (round 1, not F1) do that on every build, so the rows read only the claimed-lost and done-refused counts."
ev_finish
