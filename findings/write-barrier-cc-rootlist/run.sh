#!/usr/bin/env bash
# The write barrier pushes into a concurrent collection's root list that mergeCompletedCCs has freed (issue 281):
# ccscope on upstream main 300aaf276 with upstream PRs 272 and 273 (so their crashes don't end runs first), against
# the same with fork PR 44 (HM_HH_maybeRequestCC merges finished collections only at the leaf's depth); and
# upstream main 41dbc1ad9, which has all three (PR 44 as upstream PR 292; main41), against fork PR 79 on it (pr79: a
# finished collection's root list closed under its locks and freed through EBR). Builds alternate one run at a time, the
# order changed every round. Every crash is put in a class from its first frames,
# as in crash-family-2:
#   barrier  pthread_mutex_lock / CC_stack_push under Assignable_writeBarrier: this finding
#   C        issue 274's crash in the block allocator (neither build fixes it)
#   A, B     upstream PRs 272's and 273's crashes (both builds have the fixes; expected 0)
#   other    anything else
# Usage: ./run.sh    Settings: RUNS (20 per build and cell), PROCS ("8"), ARGSETS ("2 6 200 w|2 6 200 ewr|2 6 1000 ewr"; sets
# separated by |), WB_BUILDS ("main fix main41 pr79"), MPL_CF2_AB300, MPL_BFIX_AB300, MPL_UP_41DB, MPL_P79_78A3
# (existing compilers), and those of common/lib.sh.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
RUNS=${RUNS:-20}
PROCS=${PROCS:-8}
ARGSETS=${ARGSETS:-2 6 200 w|2 6 200 ewr|2 6 1000 ewr}
EV_TLIMIT=${WB_TLIMIT:-120}
R="cc-seq-threshold-ratio 1.1 cc-threshold-ratio 1.1 min-cc-size 64K collection-threshold-ratio 1.5 min-collection-size 64K max-cc-depth 5"

ev_init write-barrier-cc-rootlist "The write barrier and a freed CC root list (issue 281): upstream main 300aaf276 + PRs 272, 273, against the same with fork PR 44"
read -r -a BL <<< "${WB_BUILDS:-main fix main41 pr79}"
ref_of() { case $1 in main) echo cf2-ab300;; fix) echo bfix-ab300;; main41) echo up-41db;; pr79) echo p79-78a3;; esac; }
for b in "${BL[@]}"; do
  M=$(ev_mpl "$(ref_of "$b")") || exit 1; ev_compile "$M" "ccscope.$b" "$HERE/ccscope.mlb" || exit 1
done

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
      # rotate the order by one every round
      order=(); n=${#BL[@]}
      for j in $(seq 0 $((n - 1))); do order+=("${BL[$(( (i + j) % n ))]}"); done
      for b in "${order[@]}"; do
        # shellcheck disable=SC2086
        ev_run "ccscope $a: $b, procs $p" ' bad 0$' "$EV_O/bin/ccscope.$b" @mpl procs "$p" $R -- $a
      done
    done
    em="barrier crashes in some runs: macOS procs 8, 13 of 40 (200 ewr) and 8 of 40 (1000 ewr); Linux x86-64 rarer (12 of 180 over procs 8-32, none at procs 8 with ewr); issue 274's crash (C) can end runs too"
    ef="no barrier crash (macOS 0 of 120, Linux 0 of 180); issue 274's crash (C) can remain"
    em2="no barrier crash: upstream PR 292 is in (this program doesn't reach the way in it leaves, ../cc-rootlist-entangled/); issue 274's crash (C) can remain"
    ef2="no barrier crash; issue 274's crash (C) can remain"
    for b in "${BL[@]}"; do
      case $b in main) e=$em;; fix) e=$ef;; main41) e=$em2;; pr79) e=$ef2;; esac
      ev_row "ccscope $a: $b, procs $p" "$e"
      ev_row_text "classes $a: $b, procs $p" "$(classes "ccscope $a: $b, procs $p")" "$e"
    done
  done
done
ev_note "\`ccscope ARGS\` with \`@mpl procs P $R\` (frequent local and concurrent collections; \`max-cc-depth 5\` is needed: none of 100 runs crashed in the barrier with 2 or 3), $RUNS runs per build, builds alternating. Right: exit 0 and \`bad 0\`. main is upstream main 300aaf276 with upstream PRs 272 and 273 (fork PRs 30, 31) merged; fix is the same with fork PR 44 (upstream PR 292); main41 is upstream main 41dbc1ad9, which has all three; pr79 is fork PR 79's head 78a3ff44a on it (branch fix-cc-stack-lifetime). A crash's class comes from its fault address and first frames (segvbt.c; on Linux named by addr2line); the barrier's fault address is processor p's lock in a root list whose \`stacks\` array is NULL: 40 + 104 p on macOS arm64, 56 + 80 p on Linux x86-64."
ev_finish
