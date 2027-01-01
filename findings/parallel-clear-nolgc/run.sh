#!/usr/bin/env bash
# Issue 261's parallel join clear. t3 (stale-suspects'
# program) on upstream main 8fc581924 + a probe (pcmain) against the same + the maintainer's proposal (pcnolgc). The
# probe prints at exit "probe: chunks freed with suspect entries N (entries M)": N > 0 means a chunk was freed while
# suspect entries still pointed into it (the window was hit). The debug runtime of main fails PR 278's assertion
# 0 == chunk->numSuspects in HM_freeChunkWithInfo when it happens.
# Then two versions of the proposal on upstream main 45d66a4e0 against that main, without the probe, crashes only: fork PR
# 87 (fix-parclear-no-lgc e8823b2b6, done by the scheduler) and fork PR 88 (fix-parclear-runtime 2129a7cbf, by the runtime). "writer and reader" is ../rb-fastpath/'s rbrepro, "wit 200 5000": one task stores new arrays into
# 5,000 refs while its sibling reads them, 200 times; here a run is right when it ends (its counts are about another bug).
# Usage: ./run.sh    Settings: RUNS (5 per release row), DRUNS (2 per debug row), D_TLIMIT (900 s), WRUNS (50 per writer
# and reader row), HRUNS (10 per t3 row of fork PRs 87 and 88), MPL_PCMAIN, MPL_PCNOLGC, and those of common/lib.sh.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
EV_KEEP=all
RUNS=${RUNS:-5}; DRUNS=${DRUNS:-2}; WRUNS=${WRUNS:-50}; HRUNS=${HRUNS:-10}
if [ "$(ev_cores)" -ge 4 ]; then P=4; else P=3; fi
R2="collection-threshold-ratio 2.0 min-collection-size 64K"
ev_init parallel-clear-nolgc "The parallel join clear (issue 261): main 8fc581924 against the maintainer's proposal, with a probe"
for b in main route; do
  case $b in main) n=pcmain ;; route) n=pcnolgc ;; esac
  M=$(ev_mpl "$n") || exit 1
  ev_compile "$M" "t3.$b" "$HERE/t3.mlb" || exit 1
  ev_compile "$M" "t3.$b.dbg" "$HERE/t3.mlb" -debug true || exit 1
done
NOERR=(-cc-opt -Wno-error=incompatible-pointer-types)   # GCC 14 and later, upstream issue 283
for b in main45 87 88; do
  case $b in main45) n=up-45d6 ;; 87) n=pcl-e882 ;; 88) n=pcl-2129 ;; esac
  M=$(ev_mpl "$n") || exit 1
  ev_compile "$M" "t3.$b" "$HERE/t3.mlb" "${NOERR[@]}" || exit 1
  ev_compile "$M" "wit.$b" "$HERE/../rb-fastpath/rbrepro.mlb" "${NOERR[@]}" || exit 1
done
CELLS=(
  "plain, procs 1, early|1|$R2|plain 12000 1000 2000 1000 left"
  "plain, procs 2|2||plain 12000 1000 2000 1000 left"
  "plain, procs $P|$P||plain 12000 1000 2000 1000 left"
  "half, procs 1, early|1|$R2|half 12000 1000 2000 1000 left"
  "half, procs 2|2||half 12000 1000 2000 1000 left"
  "tree, procs $P|$P||plain 200000 40 100000 1000 tree"
  "big, procs 2|2||big 10500 30 2000 1000 left"
)
DCELLS=("plain, procs 1, early" "half, procs 1, early" "half, procs 2")
probe() { # ROW: "K of N runs freed a chunk under a suspect entry (C chunks)"
  local f k=0 n=0 c=0 x
  for f in "$EV_O"/runs/$(echo "$1" | tr -c 'A-Za-z0-9._\n-' '_').*.txt; do
    [ -e "$f" ] || continue; n=$((n + 1))
    x=$(grep -a -m1 '^probe: chunks freed with suspect entries' "$f" | sed -E 's/.*entries ([0-9]+) \(.*/\1/')
    [ -n "$x" ] && [ "$x" -gt 0 ] && { k=$((k + 1)); c=$((c + x)); }
  done
  echo "$k of $n runs freed a chunk under a suspect entry ($c chunks)"; }
for c in "${CELLS[@]}"; do
  IFS='|' read -r lab p rts args <<< "$c"
  for i in $(seq 1 "$RUNS"); do
    if [ $((i % 2)) = 1 ]; then order="main route"; else order="route main"; fi
    for b in $order; do
      # shellcheck disable=SC2086
      ev_run "t3 $lab: $b, procs $p" ' bad 0$' "$EV_O/bin/t3.$b" @mpl procs "$p" $rts -- $args
    done
  done
  for b in main route; do
    case $b in main) e="right; the probe fires in most plain and half cells (macOS: 6 of 9 cells)" ;; route) e="right; the probe never fires (macOS: 0 of 90 runs)" ;; esac
    ev_row "t3 $lab: $b, procs $p" "$e"
    ev_row_text "probe t3 $lab: $b, procs $p" "$(probe "t3 $lab: $b, procs $p")" "$e"
  done
done
TL0=$EV_TLIMIT; EV_TLIMIT=${D_TLIMIT:-900}
for c in "${CELLS[@]}"; do
  IFS='|' read -r lab p rts args <<< "$c"
  case " ${DCELLS[*]} " in *"$lab"*) ;; *) continue ;; esac
  for i in $(seq 1 "$DRUNS"); do
    for b in main route; do
      # shellcheck disable=SC2086
      ev_run "t3 debug $lab: $b, procs $p" ' bad 0$' "$EV_O/bin/t3.$b.dbg" @mpl procs "$p" $rts -- $args
    done
  done
  ev_row "t3 debug $lab: main, procs $p" "main fails 0 == chunk->numSuspects (HM_freeChunkWithInfo) (macOS: every run)"
  ev_row "t3 debug $lab: route, procs $p" "right (macOS: every run at procs 1 and half procs 2)"
done
EV_TLIMIT=$TL0
prname() { case $1 in 88) echo "fork PR 88" ;; *) echo "fork PR 87" ;; esac; }   # main45 is the other side of both
for i in $(seq 1 "$HRUNS"); do for c in "plain 2" "plain $P" "half 2"; do for b in main45 87 88; do
  ev_run "$(prname "$b"), t3 ${c% *}, procs ${c#* }: $b" '^t3 .* bad 0$' "$EV_O/bin/t3.$b" @mpl procs "${c#* }" -- "${c% *}" 12000 1000 2000 1000 left
done; done; done
for i in $(seq 1 "$WRUNS"); do for p in 4 8; do for b in main45 87 88; do
  ev_run "$(prname "$b"), writer and reader, procs $p: $b" '^rbrepro wit .* rounds ' "$EV_O/bin/wit.$b" @mpl procs $p -- wit 200 5000
done; done; done
for r in "t3 plain, procs 2" "t3 plain, procs $P" "t3 half, procs 2" "writer and reader, procs 4" "writer and reader, procs 8"; do
  ev_row "fork PR 87, $r: main45" "Linux: crashes in some runs (writer and reader on aarch64: rarely)"
  ev_row "fork PR 87, $r: 87" "right"
  ev_row "fork PR 88, $r: 88" "right"
done
ev_note "\`t3 VARIANT N ROUNDS POST GRAIN SHAPE\` (stale-suspects' program), $RUNS runs per release row, $DRUNS per debug row (limit ${D_TLIMIT:-900} s), builds alternating; \"early\" is \`@mpl $R2\`. Right: exit 0 and \`bad 0\`. main = upstream main 8fc581924 + the probe; route = the same + try-parclear-no-lgc (the thread's minimum local-collection depth raised above the clear set's depth from the take until the set is deleted). The rows named fork PR 87 and 88 have no probe: main45 = upstream main 45d66a4e0, against both; 87 = fix-parclear-no-lgc e8823b2b6 (fork PR 87, the same change on it); 88 = fix-parclear-runtime 2129a7cbf (fork PR 88, the same window closed by the runtime's take and delete)."
ev_finish
