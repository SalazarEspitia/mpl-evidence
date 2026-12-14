#!/usr/bin/env bash
# TEMPORARY (branch tmp-review3, not for merging): the CC root-list use after free (an entangled write barrier's
# push against the merge's free of the list), forced by the probe (probe-cc-join f9329f760, which brings fork PR 70's
# d02d6f952). A copy of tmp/probe-cc-join with builds main (pccm: upstream 1928961be + the probe) and fix (pccsl:
# fix-cc-stack-lifetime 8a3be480f + the probe), each with the release and debug runtimes. test/ is a copy of mpl-gc's
# tests/cc-join-publish. Expected: uaf and other crash on main and are right on fix; off, otheroff, same right on both.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
ev_init probe-cc-stack "the CC root-list use after free, forced by the probe, without and with the lifetime fix (temporary)"
md=$(ev_mpl pccm) || exit 1; mr=$(ev_mpl pctac) || exit 1; m5=$(ev_mpl pcp5) || exit 1
rm -rf "$HERE/test/out"
SEGVBT=$EV_ROOT/common/segvbt.c BUILDS="fix5=$m5" DEBUG=1 "$HERE/test/run.sh" > "$EV_O/ccjoin.log" 2>&1; rc=$?
cp -R "$HERE/test/out/." "$EV_O/runs/" 2>/dev/null
t=$HERE/test/out/runs.tsv
if [ -r "$t" ]; then
  for m in off otheroff same other uaf; do
    ev_row_text "probe, mode $m" "$(awk -F'\t' -v m=$m '$2 == m { k = $1 " " $4 "/" $15; c[k]++ } END { for (k in c) printf "%s x%d; ", k, c[k] }' "$t" | sed 's/; $//')" "-"
  done
else ev_row_text "probe" "no runs.tsv (exit $rc; ccjoin.log)" "-"; fi
ev_note "Builds (TEMPORARY): fix5 = pcp5 (fix + probes + fork PR 5, the boot thread off its depth-0 chunk, + upstream PR 290, the barrier's traverseAndCheck argument); main = pccm (upstream 1928961be + probe f9329f760); fix = pctac (fix-cc-stack-lifetime 8a3be480f + probe + the PIN_ANY diagnostic, which only prints). Each run's output in out/runs/."
ev_finish
