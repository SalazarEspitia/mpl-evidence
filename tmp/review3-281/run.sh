#!/usr/bin/env bash
# TEMPORARY (branch tmp-review3, not for merging): a copy of findings/write-barrier-cc-rootlist with builds
# main = upstream 1928961be + PRs 272, 273 (m281) and fix = the same + fix-cc-stack-lifetime 8a3be480f (f281).
# The write barrier pushes into a concurrent collection's root list that mergeCompletedCCs has freed (issue 281):
# ccscope on upstream main 300aaf276 with upstream PRs 272 and 273 (so their crashes don't end runs first), against
# the same with fork PR 44 (HM_HH_maybeRequestCC merges finished collections only at the leaf's depth). Builds
# alternate one run at a time, the order swapped every round. Every crash is put in a class from its first frames,
# as in crash-family-2:
#   barrier  pthread_mutex_lock / CC_stack_push under Assignable_writeBarrier: this finding
#   C        issue 274's crash in the block allocator (neither build fixes it)
#   A, B     upstream PRs 272's and 273's crashes (both builds have the fixes; expected 0)
#   other    anything else
# Usage: ./run.sh    Settings: RUNS (20 per build and cell), PROCS ("8"), ARGSETS ("2 6 200 w|2 6 200 ewr|2 6 1000 ewr"; sets
# separated by |), MPL_CF2_AB300, MPL_BFIX_AB300 (existing compilers), and those of common/lib.sh.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
RUNS=${RUNS:-20}
PROCS=${PROCS:-8}
ARGSETS=${ARGSETS:-2 6 200 w|2 6 200 ewr|2 6 1000 ewr}
EV_TLIMIT=${WB_TLIMIT:-120}
R="cc-seq-threshold-ratio 1.1 cc-threshold-ratio 1.1 min-cc-size 64K collection-threshold-ratio 1.5 min-collection-size 64K max-cc-depth 5"

ev_init review3-281 "The write barrier and a freed CC root list (issue 281): upstream main 300aaf276 + PRs 272, 273, against the same with fork PR 44"
M=$(ev_mpl m281) || exit 1; ev_compile "$M" ccscope.main "$HERE/ccscope.mlb" || exit 1
M=$(ev_mpl f281) || exit 1; ev_compile "$M" ccscope.fix "$HERE/ccscope.mlb" || exit 1

classes() {
  awk -v r="$1" '
    index($0, r " run ") == 1 {
      fa = $0; sub(/.*fault address /, "", fa); sub(/,.*/, "", fa)
      fr = $0; sub(/.*frames: /, "", fr)
      n = split(fr, f, / < /); top = f[1] " " f[2] " " f[3]
      if (fa == "(nil)") fa = "0x0"
      if (top ~ /localFreeBlocks|clearOutOtherFrees|unlinkSuperBlock|prependSuperBlock|deallocateInSuperBlock|allocateBlocksWithPurpose/) c["C"]++
      else if (fr ~ /Assignable_writeBarrier/ && top ~ /pthread_mutex_lock|Assignable_writeBarrier|CC_stack/) c["barrier"]++
      else if (fa == "0x18" && top ~ /HM_foreachPublic|HM_HHC_collectLocal/) c["A"]++
      else if ((fa == "0x0" || fa == "0") && top ~ /tryUnpinOrKeepPinned|HM_foreachPublic|checkFishyChunks/) c["B"]++
      else c["other"]++
    }
    END { printf "barrier %d, C %d, A %d, B %d, other %d\n", c["barrier"], c["C"], c["A"], c["B"], c["other"] }' "$EV_O/crashes.txt" 2>/dev/null \
    || echo "barrier 0, C 0, A 0, B 0, other 0"
}

IFS='|' read -r -a SETS <<< "$ARGSETS"
for a in "${SETS[@]}"; do
  for p in $PROCS; do
    for i in $(seq 1 "$RUNS"); do
      if [ $((i % 2)) = 1 ]; then order="main fix"; else order="fix main"; fi
      for b in $order; do
        # shellcheck disable=SC2086
        ev_run "ccscope $a: $b, procs $p" ' bad 0$' "$EV_O/bin/ccscope.$b" @mpl procs "$p" $R -- $a
      done
    done
    em="barrier crashes in some runs: macOS procs 8, 13 of 40 (200 ewr) and 8 of 40 (1000 ewr); Linux x86-64 rarer (12 of 180 over procs 8-32, none at procs 8 with ewr); issue 274's crash (C) can end runs too"
    ef="no barrier crash (macOS 0 of 120, Linux 0 of 180); issue 274's crash (C) can remain"
    ev_row "ccscope $a: main, procs $p" "$em"
    ev_row_text "classes $a: main, procs $p" "$(classes "ccscope $a: main, procs $p")" "$em"
    ev_row "ccscope $a: fix, procs $p" "$ef"
    ev_row_text "classes $a: fix, procs $p" "$(classes "ccscope $a: fix, procs $p")" "$ef"
  done
done
ev_note "\`ccscope ARGS\` with \`@mpl procs P $R\` (frequent local and concurrent collections; \`max-cc-depth 5\` is needed: none of 100 runs crashed in the barrier with 2 or 3), $RUNS runs per build, builds alternating. Right: exit 0 and \`bad 0\`. main is upstream main 300aaf276 with upstream PRs 272 and 273 (fork PRs 30, 31) merged; fix is the same with fork PR 44. A crash's class comes from its fault address and first frames (segvbt.c; on Linux named by addr2line); the barrier's fault address is processor p's lock in a root list whose \`stacks\` array is NULL: 40 + 104 p on macOS arm64, 56 + 80 p on Linux x86-64."
ev_finish
