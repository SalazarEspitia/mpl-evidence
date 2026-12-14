#!/usr/bin/env bash
# TEMPORARY (branch tmp-review3, not for merging): fork PR 70's join path, forced by the probe (probe-cc-join
# f9329f760): a join stores CC_DONE into a parent whose CC registration was skipped (it has a root list), and a
# write barrier then pushes onto that list. test/ is a copy of mpl-gc's tests/cc-join-publish (NOTE.md: the path,
# the modes, the expected results). Builds: pccjd (the probe on d02d6f952) and pccj (ade6213b3 + the probe), each
# with the release and debug runtimes. Expected under SC (the same for both builds): off, same, other right; uaf
# a SIGSEGV after the list is freed (the entangled writer's race with the free, which neither order fixes).
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
ev_init probe-cc-join "fork PR 70: the join's CC_DONE into a parent with a root list, forced (probe, temporary)"
md=$(ev_mpl pccjd) || exit 1; mr=$(ev_mpl pccj) || exit 1
rm -rf "$HERE/test/out"
SEGVBT=$EV_ROOT/common/segvbt.c BUILDS="d02=$md rel=$mr" DEBUG=1 "$HERE/test/run.sh" > "$EV_O/ccjoin.log" 2>&1; rc=$?
cp -R "$HERE/test/out/." "$EV_O/runs/" 2>/dev/null
t=$HERE/test/out/runs.tsv
if [ -r "$t" ]; then
  for m in off otheroff same other uaf; do
    ev_row_text "probe, mode $m" "$(awk -F'\t' -v m=$m '$2 == m { k = $1 " " $4 "/" $15; c[k]++ } END { for (k in c) printf "%s x%d; ", k, c[k] }' "$t" | sed 's/; $//')" "-"
  done
else ev_row_text "probe" "no runs.tsv (exit $rc; ccjoin.log)" "-"; fi
ev_note "Builds (TEMPORARY): pccjd = probe-cc-join f9329f760 (on d02d6f952); pccj = ade6213b3 + f9329f760. Each run's output in out/runs/."
ev_finish
