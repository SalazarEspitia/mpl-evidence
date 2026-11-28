#!/usr/bin/env bash
# Crash family 2: the public remembered sets (upstream PRs 272 and 273, issue 274). ccscope on upstream main
# dc5ddf163 and with each fix and both, builds alternating one run at a time, every crash put in a class from its
# fault address and frames (repro/linux-crash2.sh's classify, on the frames lib.sh prints):
#   A        HM_foreachPublic dereferences NULL (fault 0x18): a chunk appended during the walk (fixed by PR 272)
#   B        a torn public entry, read before its object was written (fault 0): fixed by PR 273
#   C        an entangled store into a freed remembered-set chunk, crashing later in the block allocator (issue
#            274; neither PR touches it)
#   barrier  pthread_mutex_lock under Assignable_writeBarrier (a separate bug, in every build)
#   other    anything else
# Usage: ./run.sh    Settings: RUNS (20 per build and procs), PROCS (4; 3 under 4 cores), BUILDS_RUN ("main a b
# ab"), MPL_UP_DC5D, MPL_CF2_A, MPL_CF2_B, MPL_CF2_AB (existing compilers), and those of common/lib.sh.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../common/lib.sh"
RUNS=${RUNS:-20}
if [ -z "${PROCS:-}" ]; then if [ "$(ev_cores)" -ge 4 ]; then PROCS=4; else PROCS=3; fi; fi
BUILDS_RUN=${BUILDS_RUN:-main a b ab}
EV_TLIMIT=${CF2_TLIMIT:-120}
R="cc-seq-threshold-ratio 1.1 cc-threshold-ratio 1.1 min-cc-size 64K collection-threshold-ratio 1.5 min-collection-size 64K max-cc-depth 5"
ARGS="2 6 1000 ewr"

ev_init crash-family-2 "Crash family 2 (upstream PRs 272, 273; issue 274): crashes by class, upstream main dc5ddf163 against each fix"
for b in $BUILDS_RUN; do
  case $b in main) n=up-dc5d ;; a) n=cf2-a ;; b) n=cf2-b ;; ab) n=cf2-ab ;; *) ev_say "unknown build $b (main a b ab)"; exit 2 ;; esac
  M=$(ev_mpl "$n") || exit 1
  ev_compile "$M" "ccscope.$b" "$HERE/ccscope.mlb" || exit 1
done

for p in $PROCS; do
  for i in $(seq 1 "$RUNS"); do
    for b in $BUILDS_RUN; do
      # shellcheck disable=SC2086
      ev_run "ccscope: $b, procs $p" ' bad 0$' "$EV_O/bin/ccscope.$b" @mpl procs "$p" $R -- $ARGS
    done
  done
done

# class ROW: count each crash of ROW by class, from crashes.txt ("ROW run N: SIG, fault address FA, frames: F1 < F2 ...")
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
    END { printf "A %d, B %d, C %d, barrier %d, other %d\n", c["A"], c["B"], c["C"], c["barrier"], c["other"] }' "$EV_O/crashes.txt" 2>/dev/null \
    || echo "A 0, B 0, C 0, barrier 0, other 0"
}
for p in $PROCS; do
  for b in $BUILDS_RUN; do
    case $b in
      main) e="Linux: 15 right of 20 at procs 4 (A 4, C 1), 9 of 20 at procs 8 (A 11); macOS rarely: A in 19 of 400 runs, B in 2" ;;
      a) e="no crash in class A (Linux 0 in 160 runs over procs 4-32; macOS 0 in 280); C and barrier can remain" ;;
      b) e="no crash in class B (macOS 0 in 280; B was never seen on Linux); A remains (Linux procs 4: 3 of 20)" ;;
      ab) e="no crash in class A or B (Linux 20 of 20 right at procs 4 and 8; macOS A 0, B 0 in 400); C remains at higher procs" ;;
    esac
    ev_row "ccscope: $b, procs $p" "$e"
    ev_row_text "classes: $b, procs $p" "$(classes "ccscope: $b, procs $p")" "$e"
  done
done
ev_note "\`ccscope $ARGS\` with \`@mpl procs P $R\` (frequent local and concurrent collections), $RUNS runs per build, builds alternating one run at a time. Right: exit 0 and \`bad 0\`. A crash's class comes from its fault address and its first frames (segvbt.c's backtrace; on Linux the frames are named by addr2line)."
ev_note "main is upstream main dc5ddf163, the base the PRs were measured on and are rebased onto (5677a3830 differs from it in docs/ only)."
ev_finish
