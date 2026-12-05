#!/usr/bin/env bash
# The GC statistics of issue 106: fork PRs 24-29, each checked on its own build against upstream main, with the
# check programs of the owner's repro/cases/i106 (a port of repro/linux-catchup-a.sh part S):
#   PR 24  MPL.GC.currentHeapSize: check1's figure after building a tree lies between the tree's own size and the
#          program's peak resident memory
#   PR 25  MPL.GC.maxHeapSize: heapsize's peak at most the peak resident memory and within 20% of it; a reader's
#          smallest value during the churn not below the tree's size
#   PR 26  gc-summary's heap lines: the same with PR 26's build, and the summary's "heap in use, peak" within 20%
#          of the peak resident memory
#   PR 27  per-processor CPU time in gc-summary: check5 prints a local and a concurrent CPU-time line for each
#          processor, and no GC share above 100%
#   PR 29  two counters: the local collections' bytes in scope, summed over check5's gc-summary, smaller than
#          main's
#   PR 28  the statistics nothing updates are removed: check4-removed (uses one) doesn't compile with PR 28 and
#          compiles with main; check4's JSON summary parses and has fewer fields per thread than main's
# PR 25 is on PR 24, 26 on 25, 27 on 26, 28 on 27, as on GitHub; 24 and 29 are on upstream main 5677a3830.
# Usage: ./run.sh    Settings: N (4000000 leaves), ROUNDS (20), PROCS ("1 4"; "1 3" under 4 cores), MPL_MAIN,
# MPL_GCS_24 ... MPL_GCS_29 (existing compilers), and those of common/lib.sh.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
N=${N:-4000000}; ROUNDS=${ROUNDS:-20}
if [ -z "${PROCS:-}" ]; then if [ "$(ev_cores)" -ge 4 ]; then PROCS="1 4"; else PROCS="1 3"; fi; fi
EV_TLIMIT=${GCS_TLIMIT:-300}

ev_init gc-statistics "The GC statistics of issue 106: fork PRs 24-29, each against upstream main"
MAIN=$(ev_mpl main) || exit 1
for k in 24 25 26 27 28 29; do eval "M$k=\$(ev_mpl gcs-$k)" || exit 1; done
# shellcheck disable=SC2154
{ ev_compile "$M24" check1.pr24 "$HERE/check1.mlb" -default-type int64 \
  && ev_compile "$M25" heapsize.pr25 "$HERE/heapsize.mlb" -default-type int64 \
  && ev_compile "$M26" heapsize.pr26 "$HERE/heapsize.mlb" -default-type int64 \
  && ev_compile "$MAIN" check5.main "$HERE/check5.mlb" -default-type int64 \
  && ev_compile "$M27" check5.pr27 "$HERE/check5.mlb" -default-type int64 \
  && ev_compile "$M29" check5.pr29 "$HERE/check5.mlb" -default-type int64 \
  && ev_compile "$MAIN" check4.main "$HERE/check4.mlb" -default-type int64 \
  && ev_compile "$M28" check4.pr28 "$HERE/check4.mlb" -default-type int64 \
  && ev_compile "$MAIN" check4-removed.main "$HERE/check4-removed.mlb" -default-type int64; } || exit 1

# lastout ROW: the output file of ROW's last run (as ev_run names it)
lastout() { local n; n=$(awk -F'\t' -v r="$1" '$1 == r' "$EV_O/runs.tsv" | grep -c .); echo "$EV_O/runs/$(echo "$1" | tr -c 'A-Za-z0-9._\n-' '_').$n.txt"; }
num() { sed -nE "s/$2/\\1/p" "$1" | head -1 | tr -d ,; }   # num FILE REGEX-WITH-ONE-GROUP
le() { awk -v a="$1" -v b="$2" 'BEGIN { exit !(a != "" && b != "" && a + 0 <= b + 0) }'; }
LOW=$(awk -v n="$N" 'BEGIN { printf "%.1f", n * 80 / 1048576 }')   # the tree's size at 80 bytes a leaf (a lower bound)

# PR 24
for p in $PROCS; do
  r="PR 24 currentHeapSize: check1, procs $p"
  ev_run "$r" '^dropped, churned: current' "$EV_O/bin/check1.pr24" @mpl procs "$p" -- "$N"
  o=$(lastout "$r"); cur=$(num "$o" '^built: current ([0-9.]+) MiB.*'); rss=$EV_PEAK_MB
  v=no; le "$LOW" "$cur" && le "$cur" "$rss" && v=yes
  ev_row "$r" "runs right"
  ev_row_text "$r, the figure" "current $cur MiB after the build; peak memory $rss MB; between the tree's $LOW MiB and the peak: $v" \
    "macOS: 412-420 MiB, between 305 and the peak (607-759)"
done
# PR 25 and 26
for k in 25 26; do
  for p in $PROCS; do
    r="PR $k $( [ $k = 25 ] && echo maxHeapSize || echo "gc-summary heap lines"): heapsize, procs $p"
    ev_run "$r" '^checksum ' "$EV_O/bin/heapsize.pr$k" @mpl procs "$p" gc-summary -- "$N" "$ROUNDS"
    o=$(lastout "$r"); rss=$EV_PEAK_MB
    cur=$(num "$o" '^built: current ([0-9.]+) MiB.*'); pk=$(num "$o" '^tree dropped, churned: .* peak ([0-9.]+) MiB.*')
    rmin=$(num "$o" '^reader during churn: .* min ([0-9.]+) MiB.*')
    v1=no; le "$pk" "$rss" && le "$(awk -v r="$rss" 'BEGIN { print r * 0.8 }')" "$pk" && v1=yes
    v2=no; le "$(awk -v c="$cur" 'BEGIN { print c * 0.95 }')" "$rmin" && v2=yes
    t="maxHeapSize $pk MiB, peak memory $rss MB: at most it and within 20%: $v1; the reader's min $rmin MiB, not below the tree ($cur): $v2"
    if [ $k = 26 ]; then
      hp=$(num "$o" '^heap in use, peak: ([0-9,]+) bytes.*')
      v3=no; if grep -a -q '^Heap::' "$o" && [ -n "$hp" ]; then
        le "$hp" "$(awk -v r="$rss" 'BEGIN { printf "%.0f", r * 1048576 }')" && le "$(awk -v r="$rss" 'BEGIN { printf "%.0f", r * 1048576 * 0.8 }')" "$hp" && v3=yes; fi
      t="$t; gc-summary's Heap section, peak ${hp:-missing} bytes, within 20% of the peak memory: $v3"
    fi
    ev_row "$r" "runs right"
    ev_row_text "$r, the figures" "$t" "macOS: the peak 1.2-1.8% below the peak memory; the reader's min the tree's size"
  done
done
# PR 27 and 29 (check5, with main for comparison)
for p in $PROCS; do
  for t in main pr27 pr29; do
    ev_run "check5, $t, procs $p" 'tree sum again ' "$EV_O/bin/check5.$t" @mpl procs "$p" gc-summary -- "$N" $((ROUNDS * 2))
    eval "O_$t=\$(lastout \"check5, \$t, procs \$p\")"
    ev_row "check5, $t, procs $p" "runs right, the tree's two sums agree"
  done
  # shellcheck disable=SC2154
  o=$O_pr27; nl=$(grep -a -c '^local collections: cpu time:' "$o"); nc=$(grep -a -c '^concurrent collections: cpu time:' "$o")
  mx=$(sed -nE 's/^total GC time: .*\(([0-9.]+)%\).*/\1/p' "$o" | sort -n | tail -1)
  v1=no; [ "$nl" = "$p" ] && [ "$nc" = "$p" ] && v1=yes
  v2=no; le "$mx" 100 && v2=yes
  ev_row_text "PR 27 CPU time: check5, procs $p" "$nl local and $nc concurrent CPU-time lines for $p processors: $v1; largest GC share ${mx:-?}%, at most 100%: $v2" \
    "one of each per processor; GC share at most 100% (one processor's total time can read 'not recorded', by design)"
  inscope() { awk '/^local collections: bytes in scope:/ { gsub(",", "", $6); s += $6 } END { printf "%.0f", s }' "$1"; }
  # shellcheck disable=SC2154
  a=$(inscope "$O_main"); b=$(inscope "$O_pr29")
  v=no; le "$b" "$a" && [ "$b" != "$a" ] && v=yes
  ev_row_text "PR 29 bytes in scope: check5, procs $p" "summed over the local collections: main $(awk -v x="$a" 'BEGIN { printf "%.2f", x / 1e9 }') GB, PR 29 $(awk -v x="$b" 'BEGIN { printf "%.2f", x / 1e9 }') GB; smaller: $v" \
    "macOS: main 615 GB at procs 1 and 54 GB at procs 4, PR 29 about 1.2 GB (about 2.9 GB allocated)"
done
# PR 28
EV_LOCKED=0 EV_CWD=$HERE ev_exec "$EV_O/bin/check4-removed.pr28.compile.log" "$M28" -default-type int64 -output "$EV_O/bin/check4-removed.pr28" check4-removed.mlb
if [ "$EV_STATUS" = exit ] && [ "$EV_RC" = 0 ]; then c28=compiles; else c28="does not compile"; fi
ev_row_text "PR 28 removed statistics: check4-removed" "with PR 28: $c28; with main: compiles" "with PR 28: does not compile (bytesPromoted is gone); with main: compiles"
for t in main pr28; do
  r="check4, $t, JSON summary"
  ev_run "$r" '^promoTimeOfProc 0 ' "$EV_O/bin/check4.$t" @mpl procs 2 gc-summary gc-summary-format json gc-summary-file "$EV_O/check4.$t.json" --
  ev_row "$r" "runs right, 8 of 8 statistics printed"
  f=$(python3 -I -c 'import json,sys; d=json.load(open(sys.argv[1])); print(sorted({len(t) for t in d["perThread"]})[-1])' "$EV_O/check4.$t.json" 2>/dev/null)
  eval "F_$t=\${f:-none}"
done
# shellcheck disable=SC2154
v=no; [ "$F_pr28" != none ] && [ "$F_main" != none ] && [ "$F_pr28" -lt "$F_main" ] && v=yes
ev_row_text "PR 28 removed statistics: check4's JSON" "fields per thread: main $F_main, PR 28 $F_pr28; the JSON parses and has fewer: $v" "main 17, PR 28 4"
ev_note "n $N leaves, $ROUNDS churn rounds (check5 $((ROUNDS * 2))), compiled with \`-default-type int64\`; one run per row. Peak memory is lib.sh's (\`/usr/bin/time\`'s maximum resident size, and on macOS the larger of it and the peak footprint). Each PR runs on its own build: 25 on 24, 26 on 25, 27 on 26, 28 on 27, as on GitHub."
ev_note "Not here: PR 29's check of the live-block counter (never negative), which needs MPL's tracing runtime and the trace decoder from the source tree; it is in the owner's notes (repro/linux-catchup-a.sh part S, trace6)."
ev_finish
