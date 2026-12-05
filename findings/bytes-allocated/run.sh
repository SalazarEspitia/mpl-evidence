#!/usr/bin/env bash
# gc-summary's "total bytes allocated" counts only the program's allocation (upstream PR 254, issue 228). The pair
# as merged: upstream main before the PR (18add3dc5, "before") and the PR's merge commit (73c55d122, "after"), and
# upstream main ("main"; the weekly watch puts upstream main's head there).
#   alloc-count.sml (a loop in a par's left branch, 200,000 pairs kept live, so each local collection copies
#   them) at @mpl procs 1 gc-summary, with collection on, then off (collection-type none max-cc-depth 0): the
#   same binary allocates the same, so the two counts should agree. Before the PR the collector's to-space and
#   other runtime chunks were counted too, and the count with collection was larger.
# Usage: ./run.sh    Settings: SIDES ("before after main"; "main" alone is the watch's), RUNS (1 per row),
# MPL_UP_18AD, MPL_UP_73C5, MPL_MAIN (existing compilers), and those of common/lib.sh.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
SIDES=${SIDES:-before after main}
RUNS=${RUNS:-1}
build_of() { case $1 in before) echo up-18ad ;; after) echo up-73c5 ;; main) echo main ;; *) return 1 ;; esac; }

ev_init bytes-allocated "gc-summary's bytes allocated, with collection and without (upstream PR 254): before and after the merge, and main"
for s in $SIDES; do
  b=$(build_of "$s") || { ev_say "unknown side $s (before, after, main)"; exit 2; }
  M=$(ev_mpl "$b") || exit 1
  ev_compile "$M" "alloc-count.$s" "$HERE/alloc-count.mlb" -default-type int64 || exit 1
done
# 10,000 rounds of 1,000 pairs (i, 2i) summed, plus the 200,000 kept
OK='^14985200000$'
allocated() { awk -F': ' '/total bytes allocated/ { gsub(/[ ,a-z]/, "", $2); s += $2 } END { print s + 0 }' "$1"; }
for s in $SIDES; do
  res=""
  for i in $(seq 1 "$RUNS"); do
    ev_run "alloc-count, collection on, $s" "$OK" "$EV_O/bin/alloc-count.$s" @mpl procs 1 gc-summary -- 10000
    on_out=$EV_O/runs/alloc-count__collection_on__$s.$i.txt
    ev_run "alloc-count, collection off, $s" "$OK" "$EV_O/bin/alloc-count.$s" @mpl procs 1 collection-type none max-cc-depth 0 gc-summary -- 10000
    off_out=$EV_O/runs/alloc-count__collection_off__$s.$i.txt
    on=$(allocated "$on_out"); off=$(allocated "$off_out")
    lgcs=$(awk '/^local collections: [0-9,]+$/ { gsub(/,/, "", $3); s += $3 } END { print s + 0 }' "$on_out")
    res="$res; $(awk -v a="$on" -v b="$off" -v l="$lgcs" 'BEGIN { if (b > 0) printf "ratio %.2f (%d / %d MB, %d local collections)", a / b, a / 1e6, b / 1e6, l; else print "no count without collection" }')"
  done
  ev_row "alloc-count, collection on, $s" "right"
  ev_row "alloc-count, collection off, $s" "right"
  ev_row_text "alloc-count, $s: bytes allocated with collection / without" "${res#; }" \
    "$( [ "$s" = before ] && echo 'above 1 (Linux and macOS: 1.13): the collector'"'"'s chunks counted' || echo '1.00 (within 2%)')"
done
ev_note "\`alloc-count 10000\` at \`@mpl procs 1 gc-summary\`, then with \`collection-type none max-cc-depth 0\` added, $RUNS run(s) of each per side. The ratio is gc-summary's \"total bytes allocated\" (summed over the processors) with collection over without; the local collections are those the summary counts with collection on."
ev_finish
