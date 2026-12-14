#!/usr/bin/env bash
# The depth-0 hole through entanglement: task A publishes an array of its cells in a ref, its stolen sibling B keeps
# the cells, A drops them and allocates (local collections of A's heap), and B checks them. When the ref sits in the
# root heap, at depth 0 (a top-level val, or a ref made before the boot thread leaves its depth-0 chunk), the barriers
# skip it, B's cells aren't pinned, and A's collection frees them under B. Builds: upstream main 1928961be (main) and
# the same with fork PR 5 (pr5), each with the release and debug runtimes.
#
# Modes (ge.sml's header):
#   global  the ref is a top-level val
#   local   a ref made per round (round 0's is still in the boot thread's depth-0 chunk on main)
#   noread  as local, and B takes no cells: the control
#
# Usage: ./run.sh    Settings: RUNS (3 per build and mode), PROCS (4), N (2000 cells), C (200000 churn steps), R (5
# rounds), GE_TLIMIT (120 s per release run; debug runs 3 x), MPL_UP_1928, MPL_F5_1928 (existing compilers), and
# those of common/lib.sh.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
RUNS=${RUNS:-3}; PROCS=${PROCS:-4}; N=${N:-2000}; C=${C:-200000}; R=${R:-5}; TL=${GE_TLIMIT:-120}

ev_init global-entangle "The depth-0 hole through entanglement: upstream main 1928961be against fork PR 5"
for spec in main:up-1928 pr5:f5-1928; do
  b=${spec%%:*}; M=$(ev_mpl "${spec#*:}") || exit 1
  ev_compile "$M" "ge.$b" "$HERE/ge.mlb" || exit 1
  ev_compile "$M" "ge.$b-dbg" "$HERE/ge.mlb" -debug-runtime true || exit 1
done

BL="main pr5 main-dbg pr5-dbg"
for i in $(seq 1 "$RUNS"); do
  for mode in global local noread; do
    # builds alternate one run at a time, the order swapped every round
    if [ $((i % 2)) = 1 ]; then order=$BL; else order="pr5 main pr5-dbg main-dbg"; fi
    for b in $order; do
      tl=$TL; case $b in *-dbg) tl=$((3 * TL)) ;; esac
      EV_TLIMIT=$tl ev_run "$mode: $b" '^rounds [0-9]+ exercised [1-9][0-9]* wrong 0$' "$EV_O/bin/ge.$b" @mpl procs "$PROCS" -- \
        "$mode" "$N" "$C" "$R"
    done
  done
done

for mode in global local noread; do
  for b in $BL; do
    case $mode:$b in
      noread:*|*:pr5|*:pr5-dbg) e="all right" ;;
      *:main) e="crashes (SIGSEGV) or loses cells in most runs" ;;
      *:main-dbg) e="fails a debug check (a freed chunk's magic) or loses cells in most runs" ;;
    esac
    ev_row "$mode: $b" "$e"
  done
done
ev_note "\`ge MODE $N $C $R\` with \`@mpl procs $PROCS\`, $RUNS runs per build and mode, builds alternating; release runs killed at ${TL} s, debug at $((3 * TL)) s. Right: exit 0 and \`rounds R exercised E wrong 0\` with E at least 1 (B was stolen and took cells). main is upstream main 1928961be; pr5 is the same with fork PR 5 (fix-boot-depth0-chunk); -dbg is the debug runtime. A crash's frames come from segvbt.c."
ev_finish
