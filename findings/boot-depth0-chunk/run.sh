#!/usr/bin/env bash
# The boot thread's depth-0 chunk (fork PR 5): spork moves the original thread to depth 1 at boot, but the thread
# keeps allocating in the depth-0 root heap's current chunk, which is never collected, so a top-level ref updated
# in a loop keeps every value stored into it. Upstream main against the fork PR's head (runtime only).
#   peak     top-ref (n 100000): peak memory at procs 1 and 4, main and the fix alternating; and the count of
#            "remembered downptr 0->1" log lines at n 2000 (main one per update, the fix none)
#   stress   the fork PR's stress test against MLton's outputs (ref-N.txt): 300 rounds at procs 1 and 4, main and
#            the fix; the fix's debug runtime at 200 rounds, procs 1 and 2, with a heartbeat period of DBG_HB
# Usage: ./run.sh    Settings: PARTS ("peak stress"), RUNS (3 per peak row at procs 1), RUNS4 (9 at procs 4),
# SRUNS (2 per stress row), P4 (4; 3
# under 4 cores), DBG_HB (50000: the debug rows' heartbeat period in microseconds), MPL_MAIN, MPL_F5 (existing
# compilers), and those of common/lib.sh.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
PARTS=${PARTS:-peak stress}
part() { case " $PARTS " in *" $1 "*) return 0 ;; esac; return 1; }
RUNS=${RUNS:-3}; RUNS4=${RUNS4:-9}; SRUNS=${SRUNS:-2}
# The debug runtime checks the promotion stack's answer at every heartbeat by walking the whole stack
# (findPromotableFrame, assertions only), and the stress test's stack is 20,000 frames deep: at the default period
# (500 us) it barely moves on GitHub's runners. A longer period keeps the check and lets the test finish.
DBG_HB=${DBG_HB:-50000}
if [ -z "${P4:-}" ]; then if [ "$(ev_cores)" -ge 4 ]; then P4=4; else P4=3; fi; fi
LIMIT_MB=64   # the fix stays far below; main keeps every value (about 540 MB)

ev_init boot-depth0-chunk "The boot thread's depth-0 chunk: upstream main against fork PR 5"
MAIN=$(ev_mpl main) || exit 1
FIX=$(ev_mpl f5-2ce5) || exit 1
for b in main fix; do
  m=$MAIN; [ $b = fix ] && m=$FIX
  ev_compile "$m" "top-ref.$b" "$HERE/top-ref.mlb" -default-type int64 || exit 1
  part stress && { ev_compile "$m" "stress.$b" "$HERE/stress.mlb" -default-type int64 || exit 1; }
done
part stress && { ev_compile "$FIX" stress.fixdbg "$HERE/stress.mlb" -default-type int64 -debug-runtime true || exit 1; }

# maxpeak ROW: the largest peak (MB) of ROW's runs; minpeak ROW: the smallest; medpeak ROW: the median; overpeak ROW
# MB: how many runs passed MB
maxpeak() { awk -F'\t' -v r="$1" '$1 == r { if ($5 + 0 > m) m = $5 + 0 } END { print m + 0 }' "$EV_O/runs.tsv"; }
minpeak() { awk -F'\t' -v r="$1" '$1 == r { v = $5 + 0; if (!n++ || v < m) m = v } END { print m + 0 }' "$EV_O/runs.tsv"; }
medpeak() { awk -F'\t' -v r="$1" '$1 == r { print $5 + 0 }' "$EV_O/runs.tsv" | sort -n | awk '{ v[NR] = $1 } END { print v[int((NR + 1) / 2)] + 0 }'; }
overpeak() { awk -F'\t' -v r="$1" -v l="$2" '$1 == r && $5 + 0 > l { n++ } END { print n + 0 }' "$EV_O/runs.tsv"; }

if part peak; then
  for p in 1 "$P4"; do
    n=$RUNS; [ "$p" = 1 ] || n=$RUNS4
    for i in $(seq 1 "$n"); do
      for b in main fix; do ev_run "top-ref, $b, procs $p" '^5050$' "$EV_O/bin/top-ref.$b" @mpl procs "$p" -- 100000; done
    done
    ev_row "top-ref, main, procs $p" "right (5050)"
    ev_row "top-ref, fix, procs $p" "right (5050)"
    mm=$(maxpeak "top-ref, main, procs $p"); mf=$(maxpeak "top-ref, fix, procs $p")
    if [ "$p" = 1 ]; then
      v1=no; [ "$mf" -le "$LIMIT_MB" ] && v1=yes
      v2=no; [ "$mm" -gt "$LIMIT_MB" ] && v2=yes
      ev_row_text "top-ref peak memory, procs $p" "main largest $mm MB, fix largest $mf MB; fix at most $LIMIT_MB MB: $v1; main above $LIMIT_MB MB: $v2" \
        "main 543-546 MB, the fix 3-4 MB (Linux, macOS)"
    else
      # at procs 4 some runs of the fix keep far more on some hosts (see the README): the hard check is that every
      # run of the fix stays below every run of main, which keeps every value; the 64 MB check is on the median
      sm=$(minpeak "top-ref, main, procs $p"); df=$(medpeak "top-ref, fix, procs $p"); of=$(overpeak "top-ref, fix, procs $p" "$LIMIT_MB")
      v1=no; [ "$mf" -lt "$sm" ] && v1=yes
      v2=no; [ "$df" -le "$LIMIT_MB" ] && v2=yes
      ev_row_text "top-ref peak memory, procs $p" "main $sm-$mm MB, fix median $df MB, largest $mf MB, over $LIMIT_MB MB in $of of $RUNS4; every fix run below every main run: $v1; fix median at most $LIMIT_MB MB: $v2" \
        "procs 4: main 558-582 MB (Linux CI), 484-494 (macOS); the fix 7-8 MB on the Mac and a 16-core Linux machine; on GitHub's 4-core runners a median of 14-43 MB on most hosts, but on AWS Intel hosts 40-60% of the runs keep 100-405 MB"
    fi
  done
  # the log lines: main remembers one depth-0 -> depth-1 pointer per update, the fix none
  for b in main fix; do
    ev_exec "$EV_O/runs/log-lines.$b.txt" "$EV_O/bin/top-ref.$b" @mpl procs 1 log-level hh-promotion:info -- 2000
    eval "n_$b=\$(grep -a -c 'remembered downptr 0->1' \"\$EV_O/runs/log-lines.\$b.txt\" || true)"
  done
  # shellcheck disable=SC2154
  ev_row_text "remembered downptr 0->1 lines, n 2000, procs 1" "main $n_main, fix $n_fix" "main 2000, fix 0 (Linux, macOS)"
  ev_note "peak: \`top-ref 100000\` (a top-level ref given a fresh 100-element list 100,000 times), compiled with \`-default-type int64\`, $RUNS runs per build at procs 1 and $RUNS4 at procs $P4, alternating; peak memory as lib.sh measures it. The log lines: \`@mpl procs 1 log-level hh-promotion:info -- 2000\`."
fi

if part stress; then
  ok_300="^$(cat "$HERE/ref-300.txt")\$"; ok_200="^$(cat "$HERE/ref-200.txt")\$"   # "OK SUM N": no regex characters
  for p in 1 "$P4"; do
    for i in $(seq 1 "$SRUNS"); do
      for b in main fix; do ev_run "stress 300 rounds, $b, procs $p" "$ok_300" "$EV_O/bin/stress.$b" @mpl procs "$p" -- 300; done
    done
    ev_row "stress 300 rounds, main, procs $p" "the same as MLton (ref-300.txt)"
    ev_row "stress 300 rounds, fix, procs $p" "the same as MLton (Linux: 3 of 3 at procs 1, 4, 8, 16)"
  done
  # shellcheck disable=SC2154
  for p in 1 2; do
    for i in $(seq 1 "$SRUNS"); do ev_run "stress 200 rounds, fix, debug runtime, procs $p" "$ok_200" "$EV_O/bin/stress.fixdbg" @mpl procs "$p" heartbeat-us "$DBG_HB" -- 200; done
    ev_row "stress 200 rounds, fix, debug runtime, procs $p" "the same as MLton, no assertion, heartbeat-us $DBG_HB (Linux: procs 1, 2, 4)"
  done
  ev_note "stress: the fork PR's stress test (a growing live structure at the top level, refs and arrays updated with fresh data, par phases reading it), \`stress N\`, against the reference output for N (ref-N.txt, MLton's, from the owner's repro/cases/fork5); $SRUNS runs per row. A wrong result here would mean the fix lost an object it moved. The debug rows run with \`@mpl heartbeat-us $DBG_HB\`: at every heartbeat the debug runtime walks the whole stack to check the promotion stack (findPromotableFrame, assertions only), and this test's stack is 20,000 frames deep, so at the default 500 us it barely moves on GitHub's runners."
fi
ev_finish
