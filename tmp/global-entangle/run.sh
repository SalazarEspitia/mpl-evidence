#!/usr/bin/env bash
# TEMPORARY (branch tmp-review3, not for merging): entanglement through a global ref. Task A publishes an array of
# its cells in a ref; its stolen sibling B keeps the cells, A drops them and allocates to trigger local collections,
# and B checks them. Modes: global (the ref is a top-level val, depth 0) and local (a ref made per round). Build:
# upstream main 1928961be (m1928), release and debug runtimes. test/ is a copy of mpl-gc's tests/global-entangle.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
ev_init global-entangle "entanglement through a global ref: does the reader keep the cells? (temporary)"
mm=$(ev_mpl m1928) || exit 1
rm -rf "$HERE/test/out"
SEGVBT=$EV_ROOT/common/segvbt.c BUILDS="main=$mm" DEBUG=1 "$HERE/test/run.sh" > "$EV_O/ge.log" 2>&1; rc=$?
cp -R "$HERE/test/out/." "$EV_O/runs/" 2>/dev/null
t=$HERE/test/out/runs.tsv
if [ -r "$t" ]; then
  for m in global local; do
    ev_row_text "mode $m" "$(awk -F'\t' -v m=$m '$2 == m { k = $1 " " $4; c[k]++; w[k] += ($8 ~ /^[0-9]+$/ ? $8 : 0) } END { for (k in c) printf "%s x%d (wrong cells %d); ", k, c[k], w[k] }' "$t" | sed 's/; $//')" "-"
  done
else ev_row_text "ge" "no runs.tsv (exit $rc; ge.log)" "-"; fi
ev_note "Build (TEMPORARY): main = m1928 (upstream main 1928961be). Each run's output in out/runs/."
ev_finish
