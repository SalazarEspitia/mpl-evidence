#!/usr/bin/env bash
# Stale suspect entries (issues 260 and 261), three ways, in one table:
#   msvspots        msvspots on the base and on weak cells, alternating: the bug, and the prototype without it
#   parallel clear  t3 on the base and on weak cells: a third path, the scheduler's parallel suspect clear against
#                   a local collection
#   heap placement  msvspots on the base plus a measurement-only MPL_HEAP_HINT: bit 30 of the heap's addresses
#                   clear or set decides whether the stale writes crash
# Usage: ./run.sh    Settings: PARTS ("msvspots parallel placement"; any of them), RUNS (runs per row for every
# part; by default 10, 5 and 15), PROCS (msvspots: "2 4", "2 3" under 4 cores), HP_PROCS (heap placement: 4, 3
# under 4 cores), MPL_BASE, MPL_WEAK, MPL_HINT (existing compilers; otherwise common/build.sh builds them), and
# those of common/lib.sh.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../common/lib.sh"
PARTS=${PARTS:-msvspots parallel placement}
part() { case " $PARTS " in *" $1 "*) return 0 ;; esac; return 1; }
for p in $PARTS; do case $p in msvspots|parallel|placement) ;; *) ev_say "unknown part $p (msvspots, parallel, placement)"; exit 2 ;; esac; done
MSV="safe 2 3 0 20000 ewt"

ev_init stale-suspects "Stale suspect entries (issues 260, 261): the base against weak cells, the parallel clear, and heap placement"
if part msvspots || part parallel; then
  BASE=$(ev_mpl base) || exit 1
  WEAK=$(ev_mpl weak) || exit 1
fi

# ---- msvspots: the base against weak cells
if part msvspots; then
  N=${RUNS:-10}
  if [ "$(ev_cores)" -ge 4 ]; then MPROCS=${PROCS:-2 4}; else MPROCS=${PROCS:-2 3}; fi
  FREQ="cc-seq-threshold-ratio 1.1 cc-threshold-ratio 1.1 min-cc-size 64K collection-threshold-ratio 1.5 min-collection-size 64K"
  ev_compile "$BASE" msvspots.base "$HERE/msvspots.mlb" || exit 1
  ev_compile "$WEAK" msvspots.weak "$HERE/msvspots.mlb" || exit 1
  CELLS=()   # "label|procs|runtime options"
  for p in $MPROCS; do CELLS+=("procs $p|$p|"); last=$p; done
  CELLS+=("procs $last, frequent collections|$last|$FREQ")
  for c in "${CELLS[@]}"; do
    IFS='|' read -r lab p rts <<< "$c"
    for i in $(seq 1 "$N"); do
      for b in base weak; do
        # shellcheck disable=SC2086
        ev_run "msvspots: $b, $lab" ' bad 0$' "$EV_O/bin/msvspots.$b" @mpl procs "$p" $rts -- $MSV
      done
    done
    ev_row "msvspots: base, $lab" "Linux: crashes in most runs (32 of 80 right on our 16-core (32-thread) x86-64 machine); macOS: mostly right"
    ev_row "msvspots: weak, $lab" "all right (80 of 80 on that machine)"
  done
  ev_note "msvspots: \`msvspots $MSV\`, $N runs per row, the two builds alternating; \"frequent collections\" is \`@mpl $FREQ\`. A run is right when it exits with 0 and prints \`bad 0\`. The base's crashes land in several places (the suspect clear, the concurrent collector reading a changed pointer, program code): one cause, see the README."
fi

# ---- the parallel suspect clear against a local collection
if part parallel; then
  N=${RUNS:-5}
  P=4; [ "$(ev_cores)" -ge 4 ] || P=3      # the 4-processor rows use 3 on a 3-core machine
  R2="collection-threshold-ratio 2.0 min-collection-size 64K"
  ev_compile "$BASE" t3.base "$HERE/t3.mlb" || exit 1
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
      for b in base weak; do
        # shellcheck disable=SC2086
        ev_run "parallel clear: $b, $lab" ' bad 0$' "$EV_O/bin/t3.$b" @mpl procs "$p" $rts gc-summary -- $args
      done
    done
    ev_row "parallel clear: base, $lab" "mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine)"
    ev_row "parallel clear: weak, $lab" "all right"
  done
  # weak cells count the entries they refuse to use; the parallel clear's are the stale ones of this path
  count() { cat "$EV_O"/runs/parallel_clear__weak*.txt 2>/dev/null | grep -a "^suspect entries dropped $1" \
    | sed -E 's/.*parallel clear ([0-9]+).*/\1/' | awk '{ s += $1 } END { print s + 0 }'; }
  ev_row_text "parallel clear: stale entries weak cells met and dropped, all runs" \
    "$(count dead) pointing into freed chunks, $(count forwarded) at forwarded objects" \
    "above 0: each is a write the base makes into freed or moved memory (about 200,000 in one plain run at 2 processors)"
  ev_note "parallel clear: \`t3 VARIANT N ROUNDS POST GRAIN SHAPE\` (see t3.sml), $N runs per row, the two builds alternating; \"early collections\" is \`@mpl $R2\`. The base's stray writes mostly land where nothing shows, so its rows are mostly right; the stale-entries row counts, in weak cells' own statistics (\`@mpl gc-summary\`), how often the situation arose."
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
ev_finish
