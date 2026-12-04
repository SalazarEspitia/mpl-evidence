#!/usr/bin/env bash
# The boot thread's depth-0 chunk (fork PR 5): spork moves the original thread to depth 1 at boot, but the thread
# keeps allocating in the depth-0 root heap's current chunk, which is never collected, so a top-level ref updated
# in a loop keeps every value stored into it. Upstream main against the fork PR's head (runtime only).
#   peak     top-ref (n 100000): peak memory at procs 1 and 4, main and the fix alternating; and the count of
#            "remembered downptr 0->1" log lines at n 2000 (main one per update, the fix none)
#   stress   the fork PR's stress test against MLton's outputs (ref-N.txt): 300 rounds at procs 1 and 4, main and
#            the fix; the fix's debug runtime at 200 rounds, procs 1 and 2
# Usage: ./run.sh    Settings: PARTS ("peak stress"), RUNS (3 per peak row), SRUNS (2 per stress row), P4 (4; 3
# under 4 cores), MPL_MAIN, MPL_F5 (existing compilers), and those of common/lib.sh.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../common/lib.sh"
PARTS=${PARTS:-peak}   # temporary: the peak part only (its spread at procs 4)
part() { case " $PARTS " in *" $1 "*) return 0 ;; esac; return 1; }
RUNS=${RUNS:-3}; SRUNS=${SRUNS:-2}
if [ -z "${P4:-}" ]; then if [ "$(ev_cores)" -ge 4 ]; then P4=4; else P4=3; fi; fi
LIMIT_MB=64   # the fix stays far below; main keeps every value (about 540 MB)

ev_init boot-depth0-chunk "The boot thread's depth-0 chunk: upstream main against fork PR 5"
MAIN=$(ev_mpl main) || exit 1
FIX=$(ev_mpl f5) || exit 1
for b in main fix; do
  m=$MAIN; [ $b = fix ] && m=$FIX
  ev_compile "$m" "top-ref.$b" "$HERE/top-ref.mlb" -default-type int64 || exit 1
  part stress && { ev_compile "$m" "stress.$b" "$HERE/stress.mlb" -default-type int64 || exit 1; }
done
part stress && { ev_compile "$FIX" stress.fixdbg "$HERE/stress.mlb" -default-type int64 -debug-runtime true || exit 1; }
# TEMPORARY (tmp-f5-ad12): main on the debug runtime too, to tell a hang of the fix from the debug runtime's slowness
part stress && { ev_compile "$MAIN" stress.maindbg "$HERE/stress.mlb" -default-type int64 -debug-runtime true || exit 1; }

# maxpeak ROW: the largest peak (MB) of ROW's runs
maxpeak() { awk -F'\t' -v r="$1" '$1 == r { if ($5 + 0 > m) m = $5 + 0 } END { print m + 0 }' "$EV_O/runs.tsv"; }

if part peak; then
  for p in 1 "$P4"; do
    for i in $(seq 1 "$RUNS"); do
      for b in main fix; do ev_run "top-ref, $b, procs $p" '^5050$' "$EV_O/bin/top-ref.$b" @mpl procs "$p" -- 100000; done
    done
    ev_row "top-ref, main, procs $p" "right (5050)"
    ev_row "top-ref, fix, procs $p" "right (5050)"
    mm=$(maxpeak "top-ref, main, procs $p"); mf=$(maxpeak "top-ref, fix, procs $p")
    v1=no; [ "$mf" -le "$LIMIT_MB" ] && v1=yes
    v2=no; [ "$mm" -gt "$LIMIT_MB" ] && v2=yes
    ev_row_text "top-ref peak memory, procs $p" "main largest $mm MB, fix largest $mf MB; fix at most $LIMIT_MB MB: $v1; main above $LIMIT_MB MB: $v2" \
      "$( [ "$p" = 1 ] && echo "main 543-546 MB, the fix 3-4 MB (Linux, macOS)" || echo "procs 4: main 566-572 MB (Linux), 484-494 (macOS); the fix 7-8 MB")"
  done
  # the log lines: main remembers one depth-0 -> depth-1 pointer per update, the fix none
  for b in main fix; do
    ev_exec "$EV_O/runs/log-lines.$b.txt" "$EV_O/bin/top-ref.$b" @mpl procs 1 log-level hh-promotion:info -- 2000
    eval "n_$b=\$(grep -a -c 'remembered downptr 0->1' \"\$EV_O/runs/log-lines.\$b.txt\" || true)"
  done
  # shellcheck disable=SC2154
  ev_row_text "remembered downptr 0->1 lines, n 2000, procs 1" "main $n_main, fix $n_fix" "main 2000, fix 0 (Linux, macOS)"
  ev_note "peak: \`top-ref 100000\` (a top-level ref given a fresh 100-element list 100,000 times), compiled with \`-default-type int64\`, $RUNS runs per build and procs, alternating; peak memory as lib.sh measures it. The log lines: \`@mpl procs 1 log-level hh-promotion:info -- 2000\`."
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
  # TEMPORARY (tmp-f5-ad12): a 900 s limit, one run per build, main and the fix alternating, for the debug rows
  TL0=$EV_TLIMIT; EV_TLIMIT=900
  for p in 1 2; do
    for b in main fix; do ev_run "stress 200 rounds, $b, debug runtime, procs $p" "$ok_200" "$EV_O/bin/stress.${b}dbg" @mpl procs "$p" -- 200; done
    ev_row "stress 200 rounds, main, debug runtime, procs $p" "the same as MLton (temporary row)"
    ev_row "stress 200 rounds, fix, debug runtime, procs $p" "the same as MLton, no assertion (Linux: procs 1, 2, 4)"
  done
  EV_TLIMIT=$TL0
  ev_note "stress: the fork PR's stress test (a growing live structure at the top level, refs and arrays updated with fresh data, par phases reading it), \`stress N\`, against the reference output for N (ref-N.txt, MLton's, from the owner's repro/cases/fork5); $SRUNS runs per row. A wrong result here would mean the fix lost an object it moved."
fi
ev_finish
