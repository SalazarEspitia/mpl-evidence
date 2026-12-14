#!/usr/bin/env bash
# TEMPORARY (branch tmp-review3, not for merging): fork PR 71's race, forced by the probe (probe-lh-race fe9104409):
# path compression's stale store, under plain SC with entanglement. test/ is a copy of mpl-gc's tests/lh-race
# (its NOTE.md has the argument and the expected results). Builds: lhplain (the probe on bb9f43dbe, plain store)
# and lhcas (a0504130c, PR 71's CAS, + the probe), each with the release and debug runtimes.
# Expected: plain rows STALE (debug also asserts at hierarchical-heap-collection.c:799-800), cas rows OK.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
ev_init probe-lh-race "fork PR 71: path compression's stale store, forced (probe, temporary)"
mp=$(ev_mpl lhplain) || exit 1; mc=$(ev_mpl lhcas) || exit 1
rm -rf "$HERE/test/out"
MPL_PLAIN=$mp MPL_CAS=$mc "$HERE/test/run.sh" > "$EV_O/lhrace.log" 2>&1; rc=$?
cp -R "$HERE/test/out/." "$EV_O/runs/" 2>/dev/null
ev_row_text "probe, every row as expected (plain STALE, cas OK)" "$([ $rc = 0 ] && echo yes || echo "no (exit $rc)")" "yes"
[ -r "$HERE/test/out/runs.tsv" ] && cut -f1-8 "$HERE/test/out/runs.tsv" | while IFS= read -r l; do ev_note "run: $l"; done
ev_note "Builds (TEMPORARY): lhplain = probe-lh-race fe9104409 (on bb9f43dbe); lhcas = a0504130c + fe9104409. Each run's output in out/runs/."
ev_finish
