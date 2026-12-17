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
# Part cas: fork PR 57's compare-and-swap test (lostcas-stress.sml, copied from cas-forwarded/): W's swaps on an array
# read through a ref that the main task made, so in round 1 (the program's first fork) on main that ref is in the
# boot thread's depth-0 chunk, the barrier skips it, and Y's collections move the expected object: the swap is refused
# while the slot holds it under its new address. On main, main + fork PR 43 and fork PR 57, each with and without
# fork PR 5. Judged on round 1 only: later-round refusals on x86-64 are the read barrier's fast-path skip that fork
# PR 52 leaves open, with and without fork PR 5.
#
# Usage: ./run.sh    Settings: PARTS ("ge cas"), RUNS (3 per build and mode), PROCS (4), N (2000 cells), C (200000
# churn steps), R (5 rounds), GE_TLIMIT (120 s per release run; debug runs 3 x), CAS_RUNS (3 per build), CAS_ROUNDS
# (30 rounds of 200,000 swaps), MPL_UP_1928, MPL_F5_1928, MPL_P43_1928, MPL_P43F5_1928, MPL_F57_4253, MPL_F57F5_4253
# (existing compilers), and those of common/lib.sh.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
RUNS=${RUNS:-3}; PROCS=${PROCS:-4}; N=${N:-2000}; C=${C:-200000}; R=${R:-5}; TL=${GE_TLIMIT:-120}
CAS_RUNS=${CAS_RUNS:-3}; CAS_ROUNDS=${CAS_ROUNDS:-30}
PARTS=${PARTS:-ge cas}
for p in $PARTS; do case $p in ge|cas) ;; *) ev_say "unknown part $p (ge, cas)"; exit 2 ;; esac; done
part() { case " $PARTS " in *" $1 "*) return 0 ;; esac; return 1; }

ev_init global-entangle "The depth-0 hole through entanglement: upstream main 1928961be against fork PR 5"
if part ge; then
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
fi

if part cas; then
CC=(-cc-opt -Wno-error=incompatible-pointer-types)
CB="main pr5 pr43 pr43+pr5 pr57 pr57+pr5"
cas_build() { case $1 in main) echo up-1928 ;; pr5) echo f5-1928 ;; pr43) echo p43-1928 ;; pr43+pr5) echo p43f5-1928 ;;
  pr57) echo f57-4253 ;; pr57+pr5) echo f57f5-4253 ;; esac; }
for b in $CB; do
  M=$(ev_mpl "$(cas_build "$b")") || exit 1
  ev_compile "$M" "cas.$b" "$HERE/lostcas-stress.mlb" "${CC[@]}" || exit 1
done
# rounds with refused swaps over a row's runs ("r1x3": round 1 in 3 runs), sorted by round
refrounds() {
  local pat; pat=$(echo "$1" | tr -c 'A-Za-z0-9._\n-' '_')
  cat "$EV_O"/runs/"$pat".*.txt 2>/dev/null | grep -a -o -E '^round [0-9]+: claimed-lost [0-9]+, refused [1-9][0-9]*' \
    | awk '{print "r" substr($2, 1, length($2) - 1)}' | sort -V | uniq -c \
    | awk '{printf "%s%sx%s", (NR > 1 ? ", " : ""), $2, $1} END { if (NR == 0) printf "none" }'
}
for i in $(seq 1 "$CAS_RUNS"); do
  if [ $((i % 2)) = 1 ]; then order=$CB; else order="pr57+pr5 pr57 pr43+pr5 pr43 pr5 main"; fi
  for b in $order; do
    EV_TLIMIT=300 ev_run "cas: $b, procs 4" ' 0 with a refused swap' "$EV_O/bin/cas.$b" @mpl procs 4 -- "$CAS_ROUNDS" 200000 10
  done
done
for b in $CB; do
  case $b in *pr5) e="no refused swap in round 1 (a later round may refuse one: on x86-64, the fast-path skip)" ;;
    *) e="refused swaps in round 1 of most runs" ;; esac
  ev_row "cas: $b, procs 4" "$e"
  # (not $(case ...) inline: macOS's bash 3.2 ends the $( ) at the pattern's ")")
  case $b in *pr5) rexp="no r1" ;; *) rexp="r1 in most runs" ;; esac
  ev_row_text "cas rounds refused, $b" "$(refrounds "cas: $b, procs 4")" "$rexp"
done
ev_note "cas: \`lostcas-stress $CAS_ROUNDS 200000 10\` with \`@mpl procs 4\`, $CAS_RUNS runs per build, builds alternating, killed at 300 s; a run is right when no swap is refused in any round (the summary's \` 0 with a refused swap\`), and the rounds row lists the rounds that refused swaps over the runs (r1x3: round 1 in 3 runs). pr43 is main + fork PR 43 660467b59; pr57 is fork PR 57's head 4253ecfdc (on 1928961be); +pr5 adds fork PR 5's head 2ce571770."
fi

if part ge; then
ev_note "\`ge MODE $N $C $R\` with \`@mpl procs $PROCS\`, $RUNS runs per build and mode, builds alternating; release runs killed at ${TL} s, debug at $((3 * TL)) s. Right: exit 0 and \`rounds R exercised E wrong 0\` with E at least 1 (B was stolen and took cells). main is upstream main 1928961be; pr5 is the same with fork PR 5 (fix-boot-depth0-chunk); -dbg is the debug runtime. A crash's frames come from segvbt.c."
fi
ev_finish
