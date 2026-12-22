#!/usr/bin/env bash
# Stale suspect entries (issues 260 and 261), three ways, in one table:
#   msvspots        msvspots on the base, on upstream main and on weak cells, alternating: the bug, main's fix for its
#                   two paths (upstream PRs 277 and 278, a count of suspect entries per chunk), and the prototype
#   parallel clear  t3 on the same three: a third path, the scheduler's parallel suspect clear against a local
#                   collection, which main's counts don't cover
#   heap placement  msvspots on the base plus a measurement-only MPL_HEAP_HINT: bit 30 of the heap's addresses
#                   clear or set decides whether the stale writes crash
#   wcspace         wcspace (entangled message passing) on upstream main, the base and weak cells, alternating: the
#                   base crashes in the local collector (procs 8 and more), weak cells rarely (main dc5ddf163, run
#                   here until 2026-12-21, crashed in HM_foreachPublic: upstream PR 272, in main now)
# base is fork branch cc261-base 5336a5cc4 (before upstream PRs 277 and 278), main is upstream main 41dbc1ad9, weak is
# fork PR 36's head 99ceccb01 on it.
# Usage: ./run.sh    Settings: PARTS ("msvspots parallel placement wcspace"; any of them), RUNS (runs per row for
# every part; by default 10, 5, 15 and 5), PROCS (msvspots: "2 4", "2 3" under 4 cores), HP_PROCS (heap
# placement: 4, 3 under 4 cores), WC_PROCS (wcspace: 4, 3 under 4 cores; "4 8 16" on a big machine), WC_CELLS
# (wcspace: "deep"; "deep steady" adds steady), WC_LOG (1: the log options the Linux records ran with; 0:
# gc-summary only), WC_TLIMIT (240 s), MPL_UP_41DB, MPL_BASE, MPL_WEAK_99CE, MPL_HINT (existing compilers; otherwise
# common/build.sh builds them), and those of common/lib.sh.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
PARTS=${PARTS:-msvspots parallel placement wcspace}
part() { case " $PARTS " in *" $1 "*) return 0 ;; esac; return 1; }
for p in $PARTS; do case $p in msvspots|parallel|placement|wcspace) ;; *) ev_say "unknown part $p (msvspots, parallel, placement, wcspace)"; exit 2 ;; esac; done
MSV="safe 2 3 0 20000 ewt"

ev_init stale-suspects "Stale suspect entries (issues 260, 261): the base and upstream main against weak cells, the parallel clear, heap placement, and wcspace"
if part msvspots || part parallel || part wcspace; then
  BASE=$(ev_mpl base) || exit 1
  WEAK=$(ev_mpl weak-99ce) || exit 1
  MAIN=$(ev_mpl up-41db) || exit 1
fi

# ---- msvspots: the base, main and weak cells
if part msvspots; then
  N=${RUNS:-10}
  if [ "$(ev_cores)" -ge 4 ]; then MPROCS=${PROCS:-2 4}; else MPROCS=${PROCS:-2 3}; fi
  FREQ="cc-seq-threshold-ratio 1.1 cc-threshold-ratio 1.1 min-cc-size 64K collection-threshold-ratio 1.5 min-collection-size 64K"
  ev_compile "$BASE" msvspots.base "$HERE/msvspots.mlb" || exit 1
  ev_compile "$MAIN" msvspots.main "$HERE/msvspots.mlb" || exit 1
  ev_compile "$WEAK" msvspots.weak "$HERE/msvspots.mlb" || exit 1
  CELLS=()   # "label|procs|runtime options"
  for p in $MPROCS; do CELLS+=("procs $p|$p|"); last=$p; done
  CELLS+=("procs $last, frequent collections|$last|$FREQ")
  for c in "${CELLS[@]}"; do
    IFS='|' read -r lab p rts <<< "$c"
    for i in $(seq 1 "$N"); do
      for b in base main weak; do
        # shellcheck disable=SC2086
        ev_run "msvspots: $b, $lab" ' bad 0$' "$EV_O/bin/msvspots.$b" @mpl procs "$p" $rts -- $MSV
      done
    done
    ev_row "msvspots: base, $lab" "Linux: crashes in most runs (32 of 80 right on our 16-core (32-thread) x86-64 machine); macOS: mostly right"
    ev_row "msvspots: main, $lab" "all right (upstream PRs 277 and 278 are in)"
    ev_row "msvspots: weak, $lab" "all right (80 of 80 on that machine)"
  done
  ev_note "msvspots: \`msvspots $MSV\`, $N runs per row, the three builds alternating; \"frequent collections\" is \`@mpl $FREQ\`. A run is right when it exits with 0 and prints \`bad 0\`. The base's crashes land in several places (the suspect clear, the concurrent collector reading a changed pointer, program code): one cause, see the README."
fi

# ---- the parallel suspect clear against a local collection
if part parallel; then
  N=${RUNS:-5}
  P=4; [ "$(ev_cores)" -ge 4 ] || P=3      # the 4-processor rows use 3 on a 3-core machine
  R2="collection-threshold-ratio 2.0 min-collection-size 64K"
  ev_compile "$BASE" t3.base "$HERE/t3.mlb" || exit 1
  ev_compile "$MAIN" t3.main "$HERE/t3.mlb" || exit 1
  ev_compile "$WEAK" t3.weak "$HERE/t3.mlb" || exit 1
  CELLS=(   # "label|procs|runtime options|program arguments"
    "plain, procs 1, early collections|1|$R2|plain 12000 1000 2000 1000 left"
    "plain, procs 2|2||plain 12000 1000 2000 1000 left"
    "plain, procs $P|$P||plain 12000 1000 2000 1000 left"
    "half, procs 1, early collections|1|$R2|half 12000 1000 2000 1000 left"
    "half, procs 2|2||half 12000 1000 2000 1000 left"
    "tree, procs $P|$P||plain 200000 40 100000 1000 tree"
    "big, procs 2|2||big 10500 30 2000 1000 left"
  )
  for c in "${CELLS[@]}"; do
    IFS='|' read -r lab p rts args <<< "$c"
    for i in $(seq 1 "$N"); do
      for b in base main weak; do
        # shellcheck disable=SC2086
        ev_run "parallel clear: $b, $lab" ' bad 0$' "$EV_O/bin/t3.$b" @mpl procs "$p" $rts gc-summary -- $args
      done
    done
    ev_row "parallel clear: base, $lab" "mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine)"
    ev_row "parallel clear: main, $lab" "as the base: the counts of upstream PR 278 don't cover this path (on our 16-core machine a build of it crashed in 4-5 of 10 plain runs at procs 2 and 4)"
    ev_row "parallel clear: weak, $lab" "all right"
  done
  # weak cells count the entries they refuse to use; the parallel clear's are the stale ones of this path
  count() { cat "$EV_O"/runs/parallel_clear__weak*.txt 2>/dev/null | grep -a "^suspect entries dropped $1" \
    | sed -E 's/.*parallel clear ([0-9]+).*/\1/' | awk '{ s += $1 } END { print s + 0 }'; }
  ev_row_text "parallel clear: stale entries weak cells met and dropped, all runs" \
    "$(count dead) pointing into freed chunks, $(count forwarded) at forwarded objects" \
    "above 0: each is a write the base makes into freed or moved memory (about 200,000 in one plain run at 2 processors)"
  ev_note "parallel clear: \`t3 VARIANT N ROUNDS POST GRAIN SHAPE\` (see t3.sml), $N runs per row, the three builds alternating; \"early collections\" is \`@mpl $R2\`. The base's stray writes mostly land where nothing shows, so its rows are mostly right; the stale-entries row counts, in weak cells' own statistics (\`@mpl gc-summary\`), how often the situation arose."
fi

# ---- heap placement: bit 30 of the heap's addresses clear or set
if part placement; then
  N=${RUNS:-15}
  if [ "$(ev_cores)" -ge 4 ]; then HPP=${HP_PROCS:-4}; else HPP=${HP_PROCS:-3}; fi
  CLEAR=0x300000000000
  SET=0x300040000000
  HINT=$(ev_mpl hint) || exit 1
  ev_compile "$HINT" msvspots.hint "$HERE/msvspots.mlb" || exit 1
  R_DEF="heap placement: default"
  R_CLR="heap placement: bit 30 clear (MPL_HEAP_HINT=$CLEAR)"
  R_SET="heap placement: bit 30 set (MPL_HEAP_HINT=$SET)"
  for i in $(seq 1 "$N"); do
    # shellcheck disable=SC2086
    EV_ENV="" ev_run "$R_DEF" ' bad 0$' "$EV_O/bin/msvspots.hint" @mpl procs "$HPP" -- $MSV
    # shellcheck disable=SC2086
    EV_ENV="MPL_HEAP_HINT=$CLEAR" ev_run "$R_CLR" ' bad 0$' "$EV_O/bin/msvspots.hint" @mpl procs "$HPP" -- $MSV
    # shellcheck disable=SC2086
    EV_ENV="MPL_HEAP_HINT=$SET" ev_run "$R_SET" ' bad 0$' "$EV_O/bin/msvspots.hint" @mpl procs "$HPP" -- $MSV
  done
  EV_ENV=""
  ev_row "$R_DEF" "Linux: in between (24 of 50 right on our 16-core (32-thread) x86-64 machine); macOS: right (5 of 5)"
  ev_row "$R_CLR" "all right (Linux 50 of 50, macOS 5 of 5)"
  ev_row "$R_SET" "crashes in most runs (Linux 4 of 50 right, macOS 2 of 5)"
  ignored=$(cat "$EV_O"/runs/heap_placement*.txt 2>/dev/null | grep -a -c 'heap-hint: \(HINT IGNORED\|WINDOW FULL\)' || true)
  ev_note "heap placement: \`msvspots $MSV\` on the build \`hint\`, procs $HPP, $N runs per row, alternating; only the environment variable differs. Runs in which the kernel did not honour the window (\"HINT IGNORED\" or \"WINDOW FULL\" on stderr): $ignored."
fi

# ---- wcspace: entangled message passing on upstream main, the base and weak cells
if part wcspace; then
  N=${RUNS:-5}
  if [ "$(ev_cores)" -ge 4 ]; then WPROCS=${WC_PROCS:-4}; else WPROCS=${WC_PROCS:-3}; fi
  WCELLS=${WC_CELLS:-deep}
  WSTEADY="small 200 40 4000 1 20000"
  WDEEP="small 20 200 2000 4 20000"
  # the runtime options of the Linux records (repro/linux-entangle-wrong.sh with A_LOG=1, its default)
  WLOG=(gc-summary)
  [ "${WC_LOG:-1}" = 1 ] && WLOG=(gc-summary log-level "block-allocator:info cc-collection:info" block-usage-sample-interval 200m)
  ev_compile "$MAIN" wcspace.main "$HERE/wcspace.mlb" || exit 1
  ev_compile "$BASE" wcspace.base "$HERE/wcspace.mlb" || exit 1
  ev_compile "$WEAK" wcspace.weak "$HERE/wcspace.mlb" || exit 1
  TL0=$EV_TLIMIT; EV_TLIMIT=${WC_TLIMIT:-240}
  # the Linux records (16 cores, 32 threads), right of runs: parts A and C of repro/linux-entangle-wrong.sh, and
  # part D for main, which was dc5ddf163 then (crash-family-2/records/)
  wc_linux() {
    case "$1 $2 $3" in
      "main deep 4") echo "18 of 30 (crashes mostly at 0x18 in HM_foreachPublic)" ;;
      "main deep 8") echo "6 of 30" ;;      "main deep 16") echo "8 of 30" ;;
      "main steady 4") echo "18 of 20" ;;   "main steady 8") echo "18 of 20" ;;   "main steady 16") echo "17 of 20" ;;
      "base deep 4") echo "9 of 10" ;;      "base deep 8") echo "3 of 10 (crashes in the local collector)" ;;
      "base deep 16") echo "5 of 10" ;;     "base steady 4") echo "10 of 10" ;;   "base steady 8") echo "10 of 10" ;;
      "base steady 16") echo "8 of 10" ;;
      "weak deep 4") echo "19 of 20" ;;     "weak deep 8") echo "20 of 20" ;;     "weak deep 16") echo "18 of 20" ;;
      "weak steady 4") echo "20 of 20" ;;   "weak steady 8") echo "19 of 20" ;;   "weak steady 16") echo "19 of 20" ;;
      *) echo "not measured" ;;
    esac
  }
  for c in $WCELLS; do
    case $c in
      deep) WARGS=$WDEEP; WX=(max-cc-depth 6) ;;
      steady) WARGS=$WSTEADY; WX=() ;;
      *) ev_say "unknown wcspace cell $c (deep, steady)"; exit 2 ;;
    esac
    for p in $WPROCS; do
      for i in $(seq 1 "$N"); do
        if [ $((i % 2)) = 1 ]; then order="main base weak"; else order="weak base main"; fi
        for b in $order; do
          # shellcheck disable=SC2086
          ev_run "wcspace: $b, $c, procs $p" ' bad 0$' "$EV_O/bin/wcspace.$b" @mpl procs "$p" "${WLOG[@]}" ${WX[@]+"${WX[@]}"} -- $WARGS
        done
        # the info log is about 12 MB a run; kept compressed
        for f in "$EV_O"/runs/wcspace__*.txt; do [ -e "$f" ] && gzip -f "$f"; done
      done
      ev_row "wcspace: main, $c, procs $p" "41dbc1ad9: not run before 2026-12-21; it has upstream PR 272, the fix of most crashes seen here. Linux, main dc5ddf163: $(wc_linux main "$c" "$p") right; macOS: wrong results too (bad N, Subscript), as on every build there"
      ev_row "wcspace: base, $c, procs $p" "mostly right at procs 4, crashes in some runs at 8 and more; Linux: $(wc_linux base "$c" "$p") right"
      ev_row "wcspace: weak, $c, procs $p" "right, but for a rare crash (localFreeBlocks); Linux: $(wc_linux weak "$c" "$p") right"
    done
  done
  EV_TLIMIT=$TL0
  ev_note "wcspace: \`wcspace $WDEEP\` with \`@mpl max-cc-depth 6\` (deep) or \`wcspace $WSTEADY\` (steady), runtime options \`${WLOG[*]}\`, $N runs per row, the three builds alternating; main is upstream main 41dbc1ad9 (dc5ddf163 until 2026-12-21). Right: exit 0 and \`bad 0\`. The crashes are races: a row of $N runs can miss them, so its expectations are soft. On Linux dc5ddf163's crashes were mostly SIGSEGV at 0x18 in \`HM_foreachPublic\` (crash family 2's A; its fix, upstream PR 272, is in the base and in main now), the base's in the local collector (\`forwardHHObjptr\`, \`tryUnpinOrKeepPinned\`), mostly at procs 8 and more; on macOS dc5ddf163 showed the same crash in \`HM_foreachPublic\`, and the program also gives wrong results on every build, weak cells included (a separate finding)."
fi
ev_finish
