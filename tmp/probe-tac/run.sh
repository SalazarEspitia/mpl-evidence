#!/usr/bin/env bash
# TEMPORARY (branch tmp-review3, not for merging): the debug write barrier's traverseAndCheck PIN_ANY assertion
# (decheck.c:339), with a test-only diagnostic (probe-tac 06cdfc58c) that prints the object's pin state when the
# check is about to fail and each PIN_ANY pin replaced by a shallower pin. One build: fix-cc-stack-lifetime 9fc9e0638
# + probe-cc-join + probe-tac (pctac), release and debug; modes other and uaf, 3 runs each.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
ev_init probe-tac "the debug barrier's traverseAndCheck PIN_ANY assertion, with a diagnostic (temporary)"
mr=$(ev_mpl pctac) || exit 1
rm -rf "$HERE/test/out"
SEGVBT=$EV_ROOT/common/segvbt.c MODES="other uaf" RUNS=3 BUILDS="fix=$mr" DEBUG=1 "$HERE/test/run.sh" > "$EV_O/ccjoin.log" 2>&1; rc=$?
cp -R "$HERE/test/out/." "$EV_O/runs/" 2>/dev/null
grep -a -h "tac-probe" "$HERE"/test/out/runs/*-dbg.*.txt 2>/dev/null | sort | uniq -c | sort -rn | head -40 > "$EV_O/tac-lines.txt"
while IFS= read -r l; do ev_note "tac: $l"; done < "$EV_O/tac-lines.txt"
t=$HERE/test/out/runs.tsv
if [ -r "$t" ]; then
  for m in other uaf; do
    ev_row_text "probe, mode $m" "$(awk -F'\t' -v m=$m '$2 == m { k = $1 " " $4 "/" $15; c[k]++ } END { for (k in c) printf "%s x%d; ", k, c[k] }' "$t" | sed 's/; $//')" "-"
  done
else ev_row_text "probe" "no runs.tsv (exit $rc; ccjoin.log)" "-"; fi
ev_note "Build (TEMPORARY): fix = pctac (fix-cc-stack-lifetime 9fc9e0638 + probe-cc-join f9329f760 + probe-tac 06cdfc58c, merged). Each run's output in out/runs/."
ev_finish
