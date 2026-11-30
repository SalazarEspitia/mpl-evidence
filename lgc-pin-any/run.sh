#!/usr/bin/env bash
# The local collector frees PIN_ANY objects after make_entangled lowers their unpin depth (issue 282): t269s's
# wide-list payloads on upstream main 300aaf276 against fork PR 45 ("convert": tryUnpinOrKeepPinned marks and
# scans a PIN_ANY object whose down-pointer entry it drops), the two builds alternating.
# Usage: ./run.sh    Settings: SIDES ("main fix"; "main" alone is the watch's), RUNS (5 per row), PROCS ("8"),
# MODES ("vvec1 vtup2 vlist"), MAIN_BUILD (up-300a; the watch sets main), MPL_UP_300A, MPL_PIN, MPL_MAIN (existing
# compilers), and those of common/lib.sh.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../common/lib.sh"
SIDES=${SIDES:-main fix}
RUNS=${RUNS:-5}
PROCS=${PROCS:-8}
MODES=${MODES:-vvec1 vtup2 vlist}
MAIN_BUILD=${MAIN_BUILD:-up-300a}
EV_TLIMIT=${PIN_TLIMIT:-120}

ev_init lgc-pin-any "The local collector and PIN_ANY objects make_entangled re-pinned (issue 282): upstream main 300aaf276 against fork PR 45"
for b in $SIDES; do
  case $b in main) M=$(ev_mpl "$MAIN_BUILD") || exit 1 ;; fix) M=$(ev_mpl pin) || exit 1 ;; *) ev_say "unknown side $b (main, fix)"; exit 2 ;; esac
  ev_compile "$M" "t269s.$b" "$HERE/t269s.mlb" || exit 1
done
args_of() { case $1 in vvec1) echo "vvec1 1500 500 10 0 l" ;; vtup2) echo "vtup2 1500 2000 10 0 l" ;; vlist) echo "vlist 1500 2000 10 0 l" ;;
  *) ev_say "unknown mode $1"; return 2 ;; esac; }
for p in $PROCS; do
  for m in $MODES; do
    a=$(args_of "$m") || exit 2
    for i in $(seq 1 "$RUNS"); do
      if [ $((i % 2)) = 1 ]; then order=$SIDES; else order=$(echo "$SIDES" | awk '{ for (i = NF; i > 0; i--) printf "%s ", $i }'); fi
      for b in $order; do
        # shellcheck disable=SC2086
        ev_run "t269s $m: $b, procs $p" ' ok$' "$EV_O/bin/t269s.$b" @mpl procs "$p" -- $a
      done
    done
    case " $SIDES " in *" main "*) ev_row "t269s $m: main, procs $p" "wrong or crashed in most runs (macOS procs 8: 4 of 15 right over the three payloads; Linux x86-64 procs 8 and 16: 7 of 30)" ;; esac
    case " $SIDES " in *" fix "*) ev_row "t269s $m: fix, procs $p" "all right (macOS 15 of 15, Linux 30 of 30)" ;; esac
  done
done
ev_note "\`t269s MODE 1500 N 10 0 l\` (issue 269's racy list build, its cells holding vectors whose elements live in a deeper heap; N is 500 for vvec1, 2000 otherwise), $RUNS runs per row, builds alternating, procs $PROCS, default runtime settings. Right: exit 0 and a first line ending \` ok\`. main's failures: wrong results, \`Fail: Sequence.length\`, segfaults or bus errors, or \`cannot handle tag N\` from the concurrent collector. The race needs several processors: at procs 2 the rule never fired."
ev_finish
