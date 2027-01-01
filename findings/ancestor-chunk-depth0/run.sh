#!/usr/bin/env bash
# Issue 310: with min-collection-depth 1, a local collection can leave the program allocating in the root heap, which is never
# collected. One program (top-ref-gc.sml) on upstream main, with default settings and with min-collection-depth 1, in turn.
# Usage: ./run.sh    Settings: RUNS (3 per row), P4 (4; 3 under 4 cores), and those of common/lib.sh.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
RUNS=${RUNS:-3}; LIMIT_MB=64
if [ -z "${P4:-}" ]; then if [ "$(ev_cores)" -ge 4 ]; then P4=4; else P4=3; fi; fi
ev_init ancestor-chunk-depth0 "A local collection at depth 1 leaves the program allocating in the root heap: default settings against min-collection-depth 1"
m=$(ev_mpl up-45d6) || exit 1
ev_compile "$m" top-ref-gc "$HERE/top-ref-gc.mlb" -default-type int64 || exit 1
# peak min|max ROW: the smallest or largest peak (MB) of ROW's runs
peak() { awk -F'\t' -v k="$1" -v r="$2" '$1 == r { v = $5 + 0; if (!n++ || (k == "min" ? v < m : v > m)) m = v } END { print m + 0 }' "$EV_O/runs.tsv"; }
for p in 1 "$P4"; do
  d="default settings, procs $p"; o="min-collection-depth 1, procs $p"
  for i in $(seq 1 "$RUNS"); do
    ev_run "$d" '^5050$' "$EV_O/bin/top-ref-gc" @mpl procs "$p" -- 100000
    ev_run "$o" '^5050$' "$EV_O/bin/top-ref-gc" @mpl procs "$p" min-collection-depth 1 -- 100000
  done
  ev_row "$d" "right (5050)"; ev_row "$o" "right (5050)"
  dl=$(peak max "$d"); ds=$(peak min "$d"); ol=$(peak max "$o"); os=$(peak min "$o")
  v1=no; [ "$dl" -le "$LIMIT_MB" ] && v1=yes
  v2=no; [ "$os" -gt "$LIMIT_MB" ] && v2=yes
  v3=no; [ "$dl" -lt "$os" ] && v3=yes
  ev_row_text "peak memory, procs $p" "default $ds-$dl MB, min-collection-depth 1 $os-$ol MB; default at most $LIMIT_MB MB: $v1; min-collection-depth 1 above $LIMIT_MB MB: $v2; every default run below every other run: $v3" "a few MB against about 540 MB"
done
ev_note "One build, upstream main 45d66a4e0, compiled with \`-default-type int64\`. $RUNS runs per row, alternating. Peak memory as lib.sh measures it."
ev_finish
