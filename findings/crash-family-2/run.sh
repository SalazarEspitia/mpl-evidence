#!/usr/bin/env bash
# Crash family 2: the public remembered sets (upstream PRs 272 and 273, issue 274), in two parts:
#   ccscope  ccscope on upstream main dc5ddf163 and with each fix and both, builds alternating one run at a time
#   wcspace  wcspace, a second program, on main and with one fix each (PR 272, PR 273, issue 260's fix): the
#            crash in HM_foreachPublic is class A, and only PR 272 removes it
# Every crash is put in a class from its fault address and frames (repro/linux-crash2.sh's classify, on the frames
# lib.sh prints):
#   A        HM_foreachPublic dereferences NULL (fault 0x18): a chunk appended during the walk (fixed by PR 272)
#   B        a torn public entry, read before its object was written (fault 0): fixed by PR 273
#   C        an entangled store into a freed remembered-set chunk, crashing later in the block allocator (issue
#            274; neither PR touches it)
#   barrier  pthread_mutex_lock under Assignable_writeBarrier (a separate bug, in every build)
#   other    anything else
# Usage: ./run.sh    Settings: PARTS ("ccscope wcspace"; either), RUNS (ccscope: 20 per build and procs; also
# wcspace's when set), PROCS (4; 3 under 4 cores), BUILDS_RUN (ccscope: "main a b ab"), WC_RUNS (wcspace: 5 per
# build and procs), WC_PROCS (wcspace: as PROCS; "4 8 16" on a big machine), WC_BUILDS ("main a b lgc"), WC_LOG
# (1: the log options of the Linux records; 0: gc-summary only), WC_TLIMIT (240 s), MPL_UP_DC5D, MPL_CF2_A,
# MPL_CF2_B, MPL_CF2_AB, MPL_LGC260 (existing compilers), and those of common/lib.sh.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
PARTS=${PARTS:-ccscope wcspace}
part() { case " $PARTS " in *" $1 "*) return 0 ;; esac; return 1; }
for p in $PARTS; do case $p in ccscope|wcspace) ;; *) ev_say "unknown part $p (ccscope, wcspace)"; exit 2 ;; esac; done
RUNS_IN=${RUNS:-}
RUNS=${RUNS:-20}
if [ -z "${PROCS:-}" ]; then if [ "$(ev_cores)" -ge 4 ]; then PROCS=4; else PROCS=3; fi; fi
BUILDS_RUN=${BUILDS_RUN:-main a b ab}
EV_TLIMIT=${CF2_TLIMIT:-120}
R="cc-seq-threshold-ratio 1.1 cc-threshold-ratio 1.1 min-cc-size 64K collection-threshold-ratio 1.5 min-collection-size 64K max-cc-depth 5"
ARGS="2 6 1000 ewr"

ev_init crash-family-2 "Crash family 2 (upstream PRs 272, 273; issue 274): crashes by class, upstream main dc5ddf163 against each fix"
build_of() {
  case $1 in main) echo up-dc5d ;; a) echo cf2-a ;; b) echo cf2-b ;; ab) echo cf2-ab ;; lgc) echo lgc260 ;;
    *) ev_say "unknown build $1 (main a b ab lgc)"; return 2 ;; esac
}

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

# ---- ccscope: main, each fix, and both
if part ccscope; then
  for b in $BUILDS_RUN; do
    n=$(build_of "$b") || exit 2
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
fi

# ---- wcspace: main and one fix each; the crash in HM_foreachPublic (class A)
if part wcspace; then
  WN=${WC_RUNS:-${RUNS_IN:-5}}
  WPROCS=${WC_PROCS:-$PROCS}
  WBUILDS=${WC_BUILDS:-main a b lgc}
  WDEEP="small 20 200 2000 4 20000"
  # the runtime options of the Linux records (repro/linux-entangle-wrong.sh with A_LOG=1, its default)
  WLOG=(gc-summary)
  [ "${WC_LOG:-1}" = 1 ] && WLOG=(gc-summary log-level "block-allocator:info cc-collection:info" block-usage-sample-interval 200m)
  for b in $WBUILDS; do
    n=$(build_of "$b") || exit 2
    M=$(ev_mpl "$n") || exit 1
    ev_compile "$M" "wcspace.$b" "$HERE/wcspace.mlb" || exit 1
  done
  TL0=$EV_TLIMIT; EV_TLIMIT=${WC_TLIMIT:-240}
  for p in $WPROCS; do
    for i in $(seq 1 "$WN"); do
      if [ $((i % 2)) = 1 ]; then order=$WBUILDS; else order=$(echo "$WBUILDS" | awk '{ for (i = NF; i > 0; i--) printf "%s ", $i }'); fi
      for b in $order; do
        # shellcheck disable=SC2086
        ev_run "wcspace: $b, deep, procs $p" ' bad 0$' "$EV_O/bin/wcspace.$b" @mpl procs "$p" "${WLOG[@]}" max-cc-depth 6 -- $WDEEP
      done
      # the info log is about 12 MB a run; kept compressed
      for f in "$EV_O"/runs/wcspace__*.txt; do [ -e "$f" ] && gzip -f "$f"; done
    done
  done
  EV_TLIMIT=$TL0
  for p in $WPROCS; do
    for b in $WBUILDS; do
      case $b in
        main) e="class A in some runs; Linux (procs 4, 8, 16): A in 7 of 30 runs (2, 3, 2), 10 of 30 right" ;;
        a) e="no crash in class A (Linux 0 in 30 runs at procs 4-16); other crashes remain (16 of 30 right)" ;;
        b) e="A remains (Linux: A in 4 of 30 runs at procs 4-16, 12 of 30 right)" ;;
        lgc) e="A remains (Linux: crashes in HM_foreachPublic in 10 of 30 runs at procs 4-16, 8 of them class A; 11 of 30 right)" ;;
        ab) e="not measured on Linux" ;;
      esac
      ev_row "wcspace: $b, deep, procs $p" "$e"
      ev_row_text "wcspace classes: $b, deep, procs $p" "$(classes "wcspace: $b, deep, procs $p")" "$e"
    done
  done
  ev_note "wcspace: \`wcspace $WDEEP\` with \`@mpl procs P ${WLOG[*]} max-cc-depth 6\`, $WN runs per build, builds alternating one run at a time; \`lgc\` is fork PR 19's head b3a633108 (issue 260's fix) on 5677a3830. Its crashes are classed as ccscope's. Only PR 272 removes the class-A crash; the other crashes (in the local collector, and C in the block allocator) stay on every one-fix build. On macOS the program also gives wrong results on every build (a separate finding)."
fi
ev_note "main is upstream main dc5ddf163, the base the PRs were measured on and are rebased onto (5677a3830 differs from it in docs/ only)."
ev_finish
