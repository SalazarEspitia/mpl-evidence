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
PARTS=${PARTS:-peak harness}   # TEMPORARY (branch tmp-f5s-harness): the folder's peak rows and the harness test
part() { case " $PARTS " in *" $1 "*) return 0 ;; esac; return 1; }
RUNS=${RUNS:-3}; RUNS4=${RUNS4:-40}; SRUNS=${SRUNS:-2}   # TEMPORARY: 40 runs at procs 4 (the folder has 9)
# The debug runtime checks the promotion stack's answer at every heartbeat by walking the whole stack
# (findPromotableFrame, assertions only), and the stress test's stack is 20,000 frames deep: at the default period
# (500 us) it barely moves on GitHub's runners. A longer period keeps the check and lets the test finish.
DBG_HB=${DBG_HB:-50000}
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
# TEMPORARY (branch tmp-f5s-harness). common/lib.sh on this branch watches a running program without starting
# processes beside it (the first look after EV_POLL; /proc read by builtins; a wait that isn't sleep). Does that
# take the harness out of the measurement? top-ref-stats on fad (fork PR 5 on ad125186b) at procs 4, a short run
# (100,000 updates, shorter than EV_POLL) and a long one (1,000,000, several looks), each run under GNU time -v:
#   quiet    nothing beside the program
#   old      the watch loop as it was: ev_mem over ev__tree (pgrep, awk and others), then sleep, from the start
#   new      the new watch loop: ev__nap, then ev__look and ev__nap
# and the same program through ev_run itself (the changed ev_exec). HRUNS (40) short and HLONG (20) long runs each,
# interleaved. Before that: what one look costs, old and new, and a self-test of ev_exec's limits on this system.
if part harness; then
  HRUNS=${HRUNS:-40}; HLONG=${HLONG:-20}
  FAD=$(ev_mpl f5ad) || exit 1
  ev_compile "$FAD" top-ref-stats.fad "$HERE/top-ref-stats.mlb" -default-type int64 || exit 1
  RT=$EV_O/runs/harness.tsv; mkdir -p "$EV_O/runs"
  printf 'label\trc\tright\tms\tpeak_mb\tuser_s\tsys_s\tvol_cs\tinvol_cs\tminflt\tstats\n' > "$RT"
  hrun() { local mode=$1 lab=$2 ok=$3; shift 3
    local f=$EV_O/runs/harness.out tf=$EV_O/runs/harness.time t0 t1 rc right=no pid m
    rm -f "$tf"
    t0=$(date +%s%N)
    /usr/bin/time -v -o "$tf" timeout 300 "$@" > "$f" 2>&1 < /dev/null & pid=$!
    case $mode in
      old) while kill -0 "$pid" 2>/dev/null; do
             m=$(ev_mem "$(echo $pid $(ev__tree "$pid") | tr ' ' ',')"); : "$(date +%s)"
             sleep "$EV_POLL"
           done ;;
      new) ev__nap "$EV_POLL"
           while kill -0 "$pid" 2>/dev/null; do ev__look "$pid"; ev__nap "$EV_POLL"; done ;;
    esac
    wait "$pid"; rc=$?; t1=$(date +%s%N)
    [ $rc = 0 ] && grep -a -q -E "$ok" "$f" && right=yes
    printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$lab" "$rc" "$right" "$(( (t1 - t0) / 1000000 ))" \
      "$(awk -F': ' '/Maximum resident set size/ { m = $2 } /User time/ { u = $2 } /System time/ { s = $2 }
          /Voluntary context switches/ { v = $2 } /Involuntary context switches/ { i = $2 } /Minor .*page faults/ { f = $2 }
          END { printf "%d\t%s\t%s\t%d\t%d\t%d", (m + 1023) / 1024, u + 0, s + 0, v, i, f }' "$tf" 2>/dev/null)" \
      "$(grep -a -m1 '^STATS ' "$f" | cut -c7-)" >> "$RT"
    [ $right = yes ] || cp "$f" "$EV_O/runs/harness-failed.$(wc -l < "$RT" | tr -d ' ').txt"
    rm -f "$f" "$tf"; }
  hsum() { awk -F'\t' -v l="$1" '$1 == l { print $5 + 0, $3 }' "$RT" | sort -n |
    awk '{ v[NR] = $1; if ($1 > 64) big++; if ($1 > 16) mid++; if ($2 == "yes") ok++ }
      END { if (!NR) { print "no runs"; exit }
        printf "%d right of %d; median %d MB, largest %d MB, over 16 MB in %d, over 64 MB in %d of %d", ok, NR, v[int((NR + 1) / 2)], v[NR], mid + 0, big + 0, NR }'; }
  hcc() { awk -F'\t' -v l="$1" '$1 == l { n++; ic += $9; if (match($11, /cc=[0-9]+/)) c += substr($11, RSTART + 3, RLENGTH - 3) }
      END { if (n) printf "collections finished %.0f, involuntary context switches %.0f (means)", c / n, ic / n }' "$RT"; }
  esum() { awk -F'\t' -v r="$1" '$1 == r { print $5 + 0, $2 }' "$EV_O/runs.tsv" | sort -n |
    awk '{ v[NR] = $1; if ($1 > 64) big++; if ($1 > 16) mid++; if ($2 == "right") ok++ }
      END { if (!NR) { print "no runs"; exit }
        printf "%d right of %d; median %d MB, largest %d MB, over 16 MB in %d, over 64 MB in %d of %d", ok, NR, v[int((NR + 1) / 2)], v[NR], mid + 0, big + 0, NR }'; }
  cpu=$(awk -F': ' '/^model name/ { print $2; exit }' /proc/cpuinfo 2>/dev/null)
  [ -z "$cpu" ] && cpu=$(lscpu 2>/dev/null | awk -F': *' '/^Model name/ { print $2; exit }')
  { uname -a; echo; lscpu; } > "$EV_O/runs/host.txt" 2>&1
  topo=$(lscpu -p=CPU,CORE,SOCKET 2>/dev/null | grep -v '^#' | awk -F, 'NF >= 2 { c[$3 ":" $2]++ } END { n = 0; t = 0; for (k in c) { n++; if (c[k] > t) t = c[k] } printf "%d cores, up to %d thread(s) each", n, t }')
  ev_row_text "harness: host" "$(uname -r); ${cpu:-?}; $(ev_cores) CPUs ($topo); bash $BASH_VERSION; reads /proc with builtins: $( [ "$EV__PROC" = 1 ] && echo yes || echo no ); waits without sleep: $( [ -n "$EV__NAPFD" ] && echo yes || echo no )" "-"
  # what one look costs: 100 looks at a sleeping process, old and new; the processes started are counted from the
  # last process id in /proc/loadavg
  lastpid() { local a b c d e; read -r a b c d e < /proc/loadavg; LASTPID=$e; }
  sleep 60 & sp=$!
  lastpid; p0=$LASTPID; t0=$(ev_now_ms)
  for i in $(seq 1 100); do m=$(ev_mem "$(echo $sp $(ev__tree "$sp") | tr ' ' ',')"); : "$(date +%s)"; done
  t1=$(ev_now_ms); lastpid; p1=$LASTPID
  for i in $(seq 1 100); do ev__look "$sp"; done
  t2=$(ev_now_ms); lastpid; p2=$LASTPID
  kill "$sp" 2>/dev/null; wait "$sp" 2>/dev/null
  ev_row_text "harness: one look at a running program" "old: $(( (t1 - t0) / 100 )).$(( (t1 - t0) % 100 / 10 )) ms and about $(( (p1 - p0) / 100 )) processes started; new: $(( (t2 - t1) * 10 )) us and $(( (p2 - p1) / 100 )) processes (the new look reported $EV__NOW KB in use for the sleeping process)" "-"
  # ev_exec's limits and peaks on this system, with small programs
  big() { echo "python3 -c 'import time; x = b\"x\" * ($1 << 20); time.sleep($2)'"; }
  st() { echo "$EV_STATUS${EV_SIG:+ $EV_SIG} rc $EV_RC, $EV_PEAK_MB MB ($EV_PEAK_SRC)"; }
  T=$EV_O/runs/selftest; mkdir -p "$T"; keepl=$EV_TLIMIT; keepm=$EV_MEM_MB
  ev_exec "$T/a" true; s1=$(st)
  ev_exec "$T/b" sh -c 'exit 3'; s2=$(st)
  ev_exec "$T/c" python3 -c 'import os, signal; os.kill(os.getpid(), signal.SIGSEGV)'; s3=$(st)
  EV_TLIMIT=1; ev_exec "$T/d" sleep 30; s4="$(st), $EV_MS ms"; EV_TLIMIT=$keepl
  EV_MEM_MB=100; ev_exec "$T/e" sh -c "$(big 400 20)"; s5=$(st)
  ev_exec "$T/f" sh -c "$(big 400 20) & wait"; s6=$(st); EV_MEM_MB=$keepm
  ev_exec "$T/g" sh -c "$(big 300 1)"; s7=$(st)
  keept=$EV__TIME; EV__TIME=""; ev_exec "$T/h" sh -c "$(big 300 1)"; s8=$(st); EV__TIME=$keept
  left=$(pgrep -f 'x = b"x"' | wc -l | tr -d ' ')
  ev_row_text "harness: ev_exec's self-test" "true: $s1; exit 3: $s2; SIGSEGV: $s3; sleep 30 under a 1 s limit: $s4; 400 MB under a 100 MB cap: $s5; the same in a child process: $s6; 300 MB for 1 s: $s7; the same without time: $s8; test programs left running: $left" "-"
  for i in $(seq 1 "$HRUNS"); do
    for mode in quiet old new; do hrun $mode "short.$mode" '^5050$' "$EV_O/bin/top-ref-stats.fad" @mpl procs "$P4" -- 100000; done
    ev_run "harness: top-ref-stats, fad, 100,000 updates, procs $P4, through ev_run" '^5050$' "$EV_O/bin/top-ref-stats.fad" @mpl procs "$P4" -- 100000
  done
  for i in $(seq 1 "$HLONG"); do
    for mode in quiet old new; do hrun $mode "long.$mode" '^5050$' "$EV_O/bin/top-ref-stats.fad" @mpl procs "$P4" -- 1000000; done
    ev_run "harness: top-ref-stats, fad, 1,000,000 updates, procs $P4, through ev_run" '^5050$' "$EV_O/bin/top-ref-stats.fad" @mpl procs "$P4" -- 1000000
  done
  for size in short long; do
    case $size in short) n="100,000" ;; long) n="1,000,000" ;; esac
    for mode in quiet old new; do
      ev_row_text "harness: $n updates, $mode" "$(hsum "$size.$mode"); $(hcc "$size.$mode")" "-"
    done
    r="harness: top-ref-stats, fad, $n updates, procs $P4, through ev_run"
    ev_row "$r" "right (5050)"
    ev_row_text "harness: $n updates, through ev_run (the changed harness)" "$(esum "$r"); median $(ev_median "$r") ms" "-"
  done
  ev_note "TEMPORARY (branch tmp-f5s-harness): harness: top-ref-stats (top-ref with MPL.GC's counters at exit) on fad (fork PR 5 on upstream ad125186b) at procs $P4, $HRUNS runs of 100,000 updates and $HLONG of 1,000,000 per mode, interleaved, each under GNU time -v (runs/harness.tsv; the host's lscpu in runs/host.txt). Modes: quiet = nothing beside the program; old = the watch loop as it was before this branch's common/lib.sh (ev_mem over ev__tree, the clock and sleep, from the program's start); new = the new loop (ev__nap, then ev__look and ev__nap). The rows 'through ev_run' are the program run by ev_run, as any folder's rows. The peak rows above them are the folder's own, with 40 runs at procs $P4."
fi
ev_finish
