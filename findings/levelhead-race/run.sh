#!/usr/bin/env bash
# Path compression's stale store (fork PR 71's last commit), forced by a test-only probe (fork branch
# probe-lh-race): a thread A compressing a path in a chunk it reached by entanglement stores a heap record's node
# after the chunk's owner B has joined that heap and kept the chunk in a local collection that retired the node.
# Builds: plain (the probe on bb9f43dbe, fork PR 71 before its CAS) and cas (fork PR 71's head with the probe), each
# with the release and debug runtimes.
#
# Modes (lhrace.sml's header): race (the race alone), uaf (the race, then both sides allocate so that the heap
# records' EBR frees the retired node while the chunk still names it, and B collects again).
#
# Usage: ./run.sh    Settings: RUNS (3 per build in race; uaf runs RUNS - 1), N (300 arrays in uaf), LH_TLIMIT (120 s
# per run), MPL_LH_PLAIN, MPL_LH_CAS (existing compilers), and those of common/lib.sh.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
RUNS=${RUNS:-3}; N=${N:-300}
UAFRUNS=$((RUNS > 1 ? RUNS - 1 : 1))
EV_TLIMIT=${LH_TLIMIT:-120}

ev_init levelhead-race "Path compression's stale store, forced by a probe: fork PR 71 without and with its CAS"
for spec in plain:lh-plain cas:lh-cas; do
  b=${spec%%:*}; M=$(ev_mpl "${spec#*:}") || exit 1
  ev_compile "$M" "lhrace.$b" "$HERE/lhrace.mlb" || exit 1
  ev_compile "$M" "lhrace.$b-dbg" "$HERE/lhrace.mlb" -debug-runtime true || exit 1
done

# Only the program's two forced collections: no CC, no policy-driven local collection, so nothing else moves the
# chunk's levelHead. procs 2: B is processor 0, A processor 1.
RT="@mpl procs 2 max-cc-depth 0 min-collection-size 1G --"
one() {  # one MODE BUILD
  # shellcheck disable=SC2086
  EV_ENV="MPL_LH_RACE=1" ev_run "$1: $2" 'lh-race: RESULT OK' "$EV_O/bin/lhrace.$2" $RT "$1" "$N"
}
for i in $(seq 1 "$RUNS"); do
  if [ $((i % 2)) = 1 ]; then order="plain cas plain-dbg cas-dbg"; else order="cas plain cas-dbg plain-dbg"; fi
  for b in $order; do one race "$b"; done
done
for i in $(seq 1 "$UAFRUNS"); do
  if [ $((i % 2)) = 1 ]; then order="plain cas cas-dbg"; else order="cas plain cas-dbg"; fi
  for b in $order; do one uaf "$b"; done
done

# probe MODE BUILD: the probe's lines in each run's output
probe() {
  local row f n=0 st=0 ok=0 none=0 dang=0 fok=0 chk=0 to=0 end=0
  row=$(echo "$1: $2" | tr -c 'A-Za-z0-9._\n-' '_')
  for f in "$EV_O/runs/$row".*.txt; do
    [ -r "$f" ] || continue; n=$((n + 1))
    if grep -a -q 'lh-race: RESULT STALE' "$f"; then st=$((st + 1))
    elif grep -a -q 'lh-race: RESULT OK' "$f"; then ok=$((ok + 1))
    else none=$((none + 1)); fi
    grep -a -q 'lh-race: FREED.*DANGLING' "$f" && dang=$((dang + 1))
    grep -a -q 'lh-race: FREED.*ok' "$f" && fok=$((fok + 1))
    [ "$(grep -a -c -E '^check [AB]: ok' "$f")" = 2 ] && chk=$((chk + 1))
    grep -a -q '^timeout' "$f" && to=$((to + 1))
    grep -a -q '^end$' "$f" && end=$((end + 1))
  done
  echo "of $n: STALE $st, OK $ok, no result $none; node freed DANGLING $dang, ok $fok; both checks ok $chk; timeouts $to; end $end"
}

for mode in race uaf; do
  bl="plain cas plain-dbg cas-dbg"; [ $mode = uaf ] && bl="plain cas cas-dbg"
  for b in $bl; do
    case $b in
      cas|cas-dbg) e="all right: RESULT OK, the program ends, both checks ok" ;;
      plain) e="wrong: RESULT STALE (the store put back a retired node); the program ends" ;;
      plain-dbg) e="crashes: RESULT STALE, then the assertion at hierarchical-heap-collection.c:799" ;;
    esac
    ev_row "$mode: $b" "$e"
    ev_row_text "probe lines, $mode, $b" "$(probe "$mode" "$b")" "plain: STALE in every run; cas: OK in every run, no timeouts"
  done
done
ev_note "\`lhrace MODE $N\` with \`MPL_LH_RACE=1\` and \`$RT\`, $RUNS runs per build in race and $UAFRUNS in uaf, builds alternating; killed at ${EV_TLIMIT} s. Right: exit 0 and \`lh-race: RESULT OK\` (the probe's verdict); the probe-lines rows count the rest. plain is the probe on bb9f43dbe (fork PR 71 before its CAS); cas is fork PR 71's head a0504130c with the probe; -dbg is the debug runtime."
ev_finish
