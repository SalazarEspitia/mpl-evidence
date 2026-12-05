#!/usr/bin/env bash
# gc-summary prints the statistics MPL maintains, and its JSON form parses (upstream PR 255). The pair as merged:
# upstream main before the PR (254325b59, "before") and the PR's merge commit (18add3dc5, "after"), and upstream
# main ("main"; the weekly watch puts upstream main's head there).
#   gc-summary.sml (a par whose left branch allocates) at @mpl procs 2 gc-summary: the human-readable summary's
#   lines of the counters MPL maintains (local and concurrent collections) and of MLton's counters that MPL never
#   updates (always 0); then gc-summary-format json: does the file parse (python3)?
# Usage: ./run.sh    Settings: SIDES ("before after main"; "main" alone is the watch's), RUNS (1 per row),
# MPL_UP_2543, MPL_UP_18AD, MPL_MAIN (existing compilers), and those of common/lib.sh.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
SIDES=${SIDES:-before after main}
RUNS=${RUNS:-1}
build_of() { case $1 in before) echo up-2543 ;; after) echo up-18ad ;; main) echo main ;; *) return 1 ;; esac; }
command -v python3 >/dev/null || { ev_say "python3 is needed to parse the JSON summary"; exit 2; }

ev_init gc-summary-live "gc-summary's live statistics and its JSON (upstream PR 255): before and after the merge, and main"
for s in $SIDES; do
  b=$(build_of "$s") || { ev_say "unknown side $s (before, after, main)"; exit 2; }
  M=$(ev_mpl "$b") || exit 1
  ev_compile "$M" "gc-summary.$s" "$HERE/gc-summary.mlb" -default-type int64 || exit 1
done
# the program prints the sum of 10,000,000 lists' lengths, 3 each
OK='^30000000$'
LIVE='local collections: bytes reclaimed|concurrent collections: wall time'
DEAD='bytes scanned|max hierarchical heap LC'
for s in $SIDES; do
  live=""; dead=""; json=""
  for i in $(seq 1 "$RUNS"); do
    ev_run "gc-summary text, $s" "$OK" "$EV_O/bin/gc-summary.$s" @mpl procs 2 gc-summary -- 10000000
    out=$EV_O/runs/gc-summary_text__$s.$i.txt   # ev_run's output file of this run
    live="$live $(grep -c -E "$LIVE" "$out" 2>/dev/null || true)"; dead="$dead $(grep -c -E "$DEAD" "$out" 2>/dev/null || true)"
    f=$EV_O/runs/gc-summary.$s.$i.json; rm -f "$f"
    ev_run "gc-summary json, $s" "$OK" "$EV_O/bin/gc-summary.$s" @mpl procs 2 gc-summary gc-summary-format json gc-summary-file "$f" -- 10000000
    if [ ! -s "$f" ]; then json="$json; no JSON file"
    elif python3 -I -c 'import json, sys; json.load(open(sys.argv[1]))' "$f" > "$f.check" 2>&1; then json="$json; parses"
    else json="$json; doesn't parse ($(tail -1 "$f.check" | sed 's/^json\.decoder\.//' | cut -c1-70))"; fi
  done
  ev_row "gc-summary text, $s" "right"
  ev_row_text "gc-summary text, $s: counter lines" "lines of live counters per run:$live; of always-0 counters:$dead" \
    "$( [ "$s" = before ] && echo 'no live counter lines, 6 always-0 ones' || echo 'live counter lines (4 per run on macOS and Linux), no always-0 ones')"
  ev_row "gc-summary json, $s" "right"
  ev_row_text "gc-summary json, $s: the JSON file" "per run:${json#;}" \
    "$( [ "$s" = before ] && echo "doesn't parse: it ends with \", }\"" || echo 'parses')"
done
ev_note "\`gc-summary 10000000\` at \`@mpl procs 2 gc-summary\` (text) and \`... gc-summary-format json gc-summary-file F\`, $RUNS run(s) of each per side. Live counter lines: those matching \`$LIVE\`; always-0 ones: \`$DEAD\` (MLton counters MPL doesn't update). The JSON file is read with python3's json module."
ev_finish
