#!/usr/bin/env bash
# An entangled write barrier's push into a finished concurrent collection's root list, against the merge's free of
# that list (mergeCompletedCCs), forced by a test-only probe (fork branch probe-cc-join). Builds: the probe on
# upstream main 1928961be (main), and the probe merged with fork PR 79 (pr79), each with the release runtime; the
# same two with fork PR 5 and upstream PR 290 added, with the debug runtime (main-5w-dbg, pr79-5w-dbg); and main and
# pr79 with the debug runtime, in the two modes that reach the push (main-dbg, pr79-dbg), where two other bugs stop
# the runs first.
#
# Modes (the probe's settings, MPL_CCJ_*; see README.md):
#   off       ccjoin same, the probe off: the program must be right
#   otheroff  ccjoin other, the probe off: the control for other and uaf
#   same      MPL_CCJ_DEPTH=1: the thread's own writes after the join push into the parent's list
#   other     MPL_CCJ_DEPTH=2 MPL_CCJ_WANT=other: the sibling B, entangled, pushes from another processor
#   uaf       as other, MPL_CCJ_UAF=1: that push waits after its NULL test until the merge reaches the free
#
# Usage: ./run.sh    Settings: RUNS (5 per build and mode), PROCS (4), N (1000), D (6), K (20000), HOLD_MS (3000),
# CCJ_TLIMIT (60 s per release run; debug runs 3 x), MPL_CCJ_MAIN, MPL_CCJ_PR79, MPL_CCJ_MAIN_5W, MPL_CCJ_PR79_5W
# (existing compilers), and those of common/lib.sh.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
RUNS=${RUNS:-5}; PROCS=${PROCS:-4}; N=${N:-1000}; D=${D:-6}; K=${K:-20000}; HOLD_MS=${HOLD_MS:-3000}
TL=${CCJ_TLIMIT:-60}

ev_init cc-rootlist-entangled "An entangled push into a finished CC's root list against its free, forced by a probe: upstream main 1928961be against fork PR 79"
for spec in main:ccj-main pr79:ccj-pr79 main-5w:ccj-main-5w pr79-5w:ccj-pr79-5w; do
  b=${spec%%:*}; M=$(ev_mpl "${spec#*:}") || exit 1
  case $b in
    *-5w) ev_compile "$M" "ccjoin.$b-dbg" "$HERE/ccjoin.mlb" -debug-runtime true || exit 1 ;;
    *) ev_compile "$M" "ccjoin.$b" "$HERE/ccjoin.mlb" || exit 1
       ev_compile "$M" "ccjoin.$b-dbg" "$HERE/ccjoin.mlb" -debug-runtime true || exit 1 ;;
  esac
done

# one BUILD MODE: one run, its row "MODE: BUILD"
one() {
  local b=$1 mode=$2 prog=same opts="" envs="MPL_CCJ_HOLD_MS=$HOLD_MS" tl=$TL
  case $mode in
    off) ;;
    otheroff) prog=other; opts="min-collection-depth 3" ;;
    same) envs="$envs MPL_CCJ_DEPTH=1" ;;
    other) prog=other; opts="min-collection-depth 3"; envs="$envs MPL_CCJ_DEPTH=2 MPL_CCJ_WANT=other" ;;
    uaf) prog=other; opts="min-collection-depth 3"; envs="$envs MPL_CCJ_DEPTH=2 MPL_CCJ_WANT=other MPL_CCJ_UAF=1" ;;
  esac
  case $b in *-dbg) tl=$((3 * TL)) ;; esac
  [ "$mode" = off ] && envs="MPL_CCJ_HOLD_MS=$HOLD_MS"
  # shellcheck disable=SC2086
  EV_ENV=$envs EV_TLIMIT=$tl ev_run "$mode: $b" ' wrong 0( |$)' "$EV_O/bin/ccjoin.$b" @mpl procs "$PROCS" $opts -- \
    "$prog" "$N" "$D" "$K"
}

# probe MODE BUILD: did the probe force the path, from each run's output (a crash prints no counts)
probe() {
  local mode=$1 b=$2 row f hit=0 miss=0 af=0 n=0
  row=$(echo "$mode: $b" | tr -c 'A-Za-z0-9._\n-' '_')
  for f in "$EV_O/runs/$row".*.txt; do
    [ -r "$f" ] || continue; n=$((n + 1))
    local jo pu ot to
    jo=$(sed -nE 's/.*ccj-probe: depth .* joins ([0-9]+).*/\1/p' "$f" | head -1)
    pu=$(sed -nE 's/.*ccj-probe: depth .* pushes ([0-9]+).*/\1/p' "$f" | head -1)
    ot=$(sed -nE 's/.*ccj-probe: depth .* other ([0-9]+).*/\1/p' "$f" | head -1)
    to=$(sed -nE 's/.*ccj-probe: depth .* timeouts ([0-9]+).*/\1/p' "$f" | head -1)
    case $mode in
      same) if [ "${jo:-0}" -ge 1 ] && [ "${pu:-0}" -ge 1 ] && [ "${to:-1}" -eq 0 ]; then hit=$((hit + 1)); else miss=$((miss + 1)); fi ;;
      other) if [ "${ot:-0}" -ge 1 ] && [ "${to:-1}" -eq 0 ]; then hit=$((hit + 1)); else miss=$((miss + 1)); fi ;;
      uaf) if grep -a -q 'ccj-probe: uaf push resumes, list freed 1' "$f"; then af=$((af + 1)); else miss=$((miss + 1)); fi ;;
    esac
  done
  case $mode in
    uaf) echo "the push resumed at the free in $af of $n runs" ;;
    *) echo "path forced (counts printed) in $hit of $n runs; not shown $miss (a crash prints no counts)" ;;
  esac
}

REL="main pr79"; DBG5="main-5w-dbg pr79-5w-dbg"; DBG="main-dbg pr79-dbg"
for i in $(seq 1 "$RUNS"); do
  for mode in off otheroff same other uaf; do
    # builds alternate one run at a time, the order swapped every round
    if [ $((i % 2)) = 1 ]; then order="$REL $DBG5"; else order="pr79 main pr79-5w-dbg main-5w-dbg"; fi
    case $mode in other|uaf) if [ $((i % 2)) = 1 ]; then order="$order $DBG"; else order="$order pr79-dbg main-dbg"; fi ;; esac
    for b in $order; do one "$b" "$mode"; done
  done
done

for mode in off otheroff same other uaf; do
  bl="$REL $DBG5"; case $mode in other|uaf) bl="$bl $DBG" ;; esac
  for b in $bl; do
    case $b:$mode in
      main:other|main:uaf) e="crashes (SIGSEGV in the barrier's push) in most runs" ;;
      main-5w-dbg:other|main-5w-dbg:uaf) e="crashes or fails a debug check in most runs (the push into the freed list)" ;;
      main-dbg:*|pr79-dbg:*) e="stops at the PIN_ANY assertion in traverseAndCheck (the depth-0 hole, fork PR 5) before the push matters; main's uaf runs may crash after the free first" ;;
      *) e="all right" ;;
    esac
    ev_row "$mode: $b" "$e"
    case $mode in
      same|other) ev_row_text "probe counts, $mode, $b" "$(probe "$mode" "$b")" "the path forced in every run that prints its counts" ;;
      uaf) ev_row_text "probe counts, $mode, $b" "$(probe "$mode" "$b")" "the push resumes at the free in every run that gets that far" ;;
    esac
  done
done
ev_note "\`ccjoin MODE $N $D $K\` with \`@mpl procs $PROCS\` (\`min-collection-depth 3\` for other), $RUNS runs per build and mode, builds alternating; release runs killed at ${TL} s, debug at $((3 * TL)) s. Right: exit 0 and \`wrong 0\`. main is the probe on upstream main 1928961be; pr79 is the probe merged with fork PR 79; -5w adds fork PR 5 (the boot thread off its depth-0 chunk) and upstream PR 290 (the debug barrier's traverseAndCheck argument); -dbg is the debug runtime. A crash's frames come from segvbt.c."
ev_finish
