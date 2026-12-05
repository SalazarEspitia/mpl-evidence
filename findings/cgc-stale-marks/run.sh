#!/usr/bin/env bash
# A concurrent collection unmarks exactly the objects it marked (upstream PR 246). The pair as merged: upstream main
# before the PR (ddb5b5c08, "before": it has PR 258, the spannable revival) and the PR's merge commit (6384f3815,
# "after"), and upstream main ("main"; the weekly watch puts upstream main's head there).
#   mutate  mutate.sml (a live table of lists overwritten at random, so the write barrier runs while concurrent
#           collections are in progress) at procs 4 with cc-seq-threshold-ratio 2: on PR 258 alone some objects
#           stay marked after a collection, the next one frees their children, and the result is wrong or the
#           program crashes
#   cgc     cgc-stale-marks.sml (each round pushes a list onto one held in a top-level ref and forks a reader) at
#           procs 4: the parallel result against a sequential one
# Usage: ./run.sh    Settings: PARTS ("mutate cgc"), SIDES ("before after main"; "main" alone is the watch's),
# RUNS (5 per mutate row), CRUNS (10 per cgc row), PROCS (4; 3 under 4 cores), MPL_UP_DDB5, MPL_UP_6384, MPL_MAIN
# (existing compilers), and those of common/lib.sh.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
PARTS=${PARTS:-mutate cgc}
for p in $PARTS; do case $p in mutate|cgc) ;; *) ev_say "unknown part $p (mutate, cgc)"; exit 2 ;; esac; done
part() { case " $PARTS " in *" $1 "*) return 0 ;; esac; return 1; }
SIDES=${SIDES:-before after main}
RUNS=${RUNS:-5}; CRUNS=${CRUNS:-10}
if [ -z "${PROCS:-}" ]; then if [ "$(ev_cores)" -ge 4 ]; then PROCS=4; else PROCS=3; fi; fi
build_of() { case $1 in before) echo up-ddb5 ;; after) echo up-6384 ;; main) echo main ;; *) return 1 ;; esac; }

ev_init cgc-stale-marks "A concurrent collection unmarks exactly what it marked (upstream PR 246): before and after the merge, and main"
for s in $SIDES; do
  b=$(build_of "$s") || { ev_say "unknown side $s (before, after, main)"; exit 2; }
  M=$(ev_mpl "$b") || exit 1
  if part mutate; then ev_compile "$M" "mutate.$s" "$HERE/mutate.mlb" || exit 1; fi
  if part cgc; then ev_compile "$M" "cgc-stale-marks.$s" "$HERE/cgc-stale-marks.mlb" -default-type int64 || exit 1; fi
done
if part mutate; then
  for s in $SIDES; do
    for i in $(seq 1 "$RUNS"); do
      ev_run "mutate, $s, procs $PROCS, cc-seq-threshold-ratio 2" "^procs $PROCS 1099149\$" "$EV_O/bin/mutate.$s" @mpl procs "$PROCS" cc-seq-threshold-ratio 2 --
    done
    if [ "$s" = before ]; then ev_row "mutate, $s, procs $PROCS, cc-seq-threshold-ratio 2" "wrong or crashed in most runs (macOS procs 4: 2 of 8 right, and 0 of 6; Linux, PR 258's heads: 0 of 8 right)"
    else ev_row "mutate, $s, procs $PROCS, cc-seq-threshold-ratio 2" "right in every run (macOS 8 of 8 at procs 4 and 2; Linux 8 of 8)"; fi
  done
  ev_note "mutate: \`mutate\` (30,000,000 random updates of a 100,000-entry table of lists) at \`@mpl procs $PROCS cc-seq-threshold-ratio 2\`, $RUNS runs per side. Right: exit 0 and \`procs $PROCS 1099149\`."
fi
if part cgc; then
  for s in $SIDES; do
    for i in $(seq 1 "$CRUNS"); do
      ev_run "cgc-stale-marks, $s, procs $PROCS" '^cgc-stale-marks: ok$' "$EV_O/bin/cgc-stale-marks.$s" @mpl procs "$PROCS" --
    done
    ev_row "cgc-stale-marks, $s, procs $PROCS" "$( [ "$s" = before ] && echo 'crashes (macOS: 13 of 13, SIGSEGV; Linux, on the main before PR 258: 0, 4 and 1 of 5 right)' || echo 'right in every run')"
  done
  ev_note "cgc: \`cgc-stale-marks\` (300 rounds) at \`@mpl procs $PROCS\`, $CRUNS runs per side. Right: exit 0 and \`cgc-stale-marks: ok\` (the parallel result equals the sequential one)."
fi
ev_finish
