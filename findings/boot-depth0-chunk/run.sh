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
PARTS=${PARTS:-fixseq bigheap}   # TEMPORARY (branch tmp-seqb-more): version B of the collection-policy fix against upstream main, more runners and a large live heap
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
# TEMPORARY (branch tmp-f5s-upstream). Two probes on upstream main ad125186b alone (no fork PR), each run under GNU
# time -v with nothing else beside it unless named (this folder's own rows aren't run):
#   seq    a sequential program whose garbage upstream main collects (top-ref-late: a top-level ref created after a
#          large array, given a fresh list N times), at procs 4 on the runner's 4 CPUs, then with fewer CPUs than
#          processors (taskset to 2 CPUs; procs 8 on the 4 CPUs), with as many (procs 2 on 2 CPUs), and with two
#          busy loops beside it; 100,000 updates (SRUNS4 runs, 40) and 1,000,000 (SLONG, 20). With MPL.GC's
#          counters (compiled with -default-type int64, as the earlier probes), and the plain program compiled
#          with no option, as someone would try it.
#   deep   a recursion DEPTH frames deep under the debug runtime (deep.sml), the same number of calls in all at
#          each depth, at the default heartbeat period and at 5000 microseconds, against the release runtime
if part seq || part deep || part fixseq || part fixdbg || part bigheap; then
  AD12=$(ev_mpl ad12) || exit 1
  UT=$EV_O/runs/upstream.tsv; mkdir -p "$EV_O/runs"
  printf 'label\trc\tright\tms\tpeak_mb\tuser_s\tsys_s\tvol_cs\tinvol_cs\tminflt\textra\n' > "$UT"
  # urun LABEL OK LIMIT NLOAD cmd...: one run under GNU time -v with NLOAD busy loops beside it; a line in upstream.tsv
  urun() { local lab=$1 ok=$2 lim=$3 nload=$4; shift 4
    local f=$EV_O/runs/upstream.out tf=$EV_O/runs/upstream.time t0 t1 rc right=no lp="" k=0
    rm -f "$tf"
    while [ "$k" -lt "$nload" ]; do sh -c 'while :; do :; done' & lp="$lp $!"; k=$((k + 1)); done
    t0=$(date +%s%N); /usr/bin/time -v -o "$tf" timeout "$lim" "$@" > "$f" 2>&1 < /dev/null; rc=$?; t1=$(date +%s%N)
    for k in $lp; do kill "$k" 2>/dev/null; wait "$k" 2>/dev/null; done
    [ $rc = 0 ] && grep -a -q -E "$ok" "$f" && right=yes
    printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$lab" "$rc" "$right" "$(( (t1 - t0) / 1000000 ))" \
      "$(awk -F': ' '/Maximum resident set size/ { m = $2 } /User time/ { u = $2 } /System time/ { s = $2 }
          /Voluntary context switches/ { v = $2 } /Involuntary context switches/ { i = $2 } /Minor .*page faults/ { f = $2 }
          END { printf "%d\t%s\t%s\t%d\t%d\t%d", (m + 1023) / 1024, u + 0, s + 0, v, i, f }' "$tf" 2>/dev/null)" \
      "$(grep -a -m1 -E '^(STATS|WALKED) ' "$f")" >> "$UT"
    [ $right = yes ] || { [ "$rc" = 124 ] || cp "$f" "$EV_O/runs/upstream-failed.$(wc -l < "$UT" | tr -d ' ').txt"; }
    rm -f "$f" "$tf"; }
  usum() { awk -F'\t' -v l="$1" '$1 == l { print $5 + 0, $4 + 0, $3, $11 }' "$UT" | sort -n > "$EV_O/runs/.s"
    local ms; ms=$(awk '{ print $2 }' "$EV_O/runs/.s" | sort -n | awk '{ v[NR] = $1 } END { print v[int((NR + 1) / 2)] }')
    awk -v ms="$ms" '{ v[NR] = $1; if ($1 > 64) big++; if ($3 == "yes") ok++; if (match($0, /cc=[0-9]+/)) { c += substr($0, RSTART + 3, RLENGTH - 3); nc++ } }
      END { if (!NR) { print "no runs"; exit }
        printf "%d right of %d; median %d MB, largest %d MB, over 64 MB in %d of %d; median %d ms", ok, NR, v[int((NR + 1) / 2)], v[NR], big + 0, NR, ms
        if (nc) printf "; collections finished %.0f (mean)", c / nc }' "$EV_O/runs/.s"
    rm -f "$EV_O/runs/.s"; }
  cpu=$(awk -F': ' '/^model name/ { print $2; exit }' /proc/cpuinfo 2>/dev/null)
  [ -z "$cpu" ] && cpu=$(lscpu 2>/dev/null | awk -F': *' '/^Model name/ { print $2; exit }')
  { uname -a; echo; lscpu; echo; lscpu -e; } > "$EV_O/runs/host.txt" 2>&1
  TOPO=$(lscpu -p=CPU,CORE,SOCKET 2>/dev/null | grep -v '^#')
  topo=$(echo "$TOPO" | awk -F, 'NF >= 2 { c[$3 ":" $2]++ } END { n = 0; t = 0; for (k in c) { n++; if (c[k] > t) t = c[k] } printf "%d cores, up to %d thread(s) each", n, t }')
  # two CPUs of two different cores (as the owner's linux-f5-spread.sh chooses them)
  TWO=$(echo "$TOPO" | awk -F, 'NF >= 2 { k = $3 ":" $2; if (!(k in a)) { a[k] = $1; ord[++nk] = k } } END { if (nk >= 2) print a[ord[1]] "," a[ord[2]] }'); TWO=${TWO:-0,1}
  ev_row_text "upstream: host" "$(uname -r); ${cpu:-?}; $(ev_cores) CPUs ($topo); the two CPUs used: $TWO; upstream main $(ref_recipe ad12 | cut -c4-12)" "-"
fi
if part seq; then
  SRUNS4=${SRUNS4:-40}; SLONG=${SLONG:-20}
  ev_compile "$AD12" top-ref-late-stats.up "$HERE/top-ref-late-stats.mlb" -default-type int64 || exit 1
  ev_compile "$AD12" top-ref-late.up "$HERE/top-ref-late.mlb" || exit 1
  S=$EV_O/bin/top-ref-late-stats.up; P=$EV_O/bin/top-ref-late.up
  for i in $(seq 1 "$SRUNS4"); do
    urun "seq: procs 4, 4 CPUs"               '^5050$' 300 0 "$S" @mpl procs 4 -- 100000
    urun "seq: procs 4, 2 CPUs (taskset)"     '^5050$' 300 0 taskset -c "$TWO" "$S" @mpl procs 4 -- 100000
    urun "seq: procs 2, 2 CPUs (taskset)"     '^5050$' 300 0 taskset -c "$TWO" "$S" @mpl procs 2 -- 100000
    urun "seq: procs 8, 4 CPUs"               '^5050$' 300 0 "$S" @mpl procs 8 -- 100000
    urun "seq: procs 4, 4 CPUs, two busy loops" '^5050$' 300 2 "$S" @mpl procs 4 -- 100000
    urun "seq: procs 1"                       '^5050$' 300 0 "$S" @mpl procs 1 -- 100000
    urun "seq: plain program, procs 4, 4 CPUs" '^5050$' 300 0 "$P" @mpl procs 4 -- 100000
    urun "seq: plain program, procs 4, 2 CPUs (taskset)" '^5050$' 300 0 taskset -c "$TWO" "$P" @mpl procs 4 -- 100000
  done
  for i in $(seq 1 "$SLONG"); do
    urun "seq: long, procs 4, 4 CPUs"           '^5050$' 300 0 "$S" @mpl procs 4 -- 1000000
    urun "seq: long, procs 4, 2 CPUs (taskset)" '^5050$' 300 0 taskset -c "$TWO" "$S" @mpl procs 4 -- 1000000
    urun "seq: long, procs 1"                   '^5050$' 300 0 "$S" @mpl procs 1 -- 1000000
  done
  for l in "procs 1" "procs 4, 4 CPUs" "procs 4, 2 CPUs (taskset)" "procs 2, 2 CPUs (taskset)" "procs 8, 4 CPUs" "procs 4, 4 CPUs, two busy loops" \
           "plain program, procs 4, 4 CPUs" "plain program, procs 4, 2 CPUs (taskset)" "long, procs 1" "long, procs 4, 4 CPUs" "long, procs 4, 2 CPUs (taskset)"; do
    ev_row_text "seq: $l" "$(usum "seq: $l")" "-"
  done
  ev_note "TEMPORARY (branch tmp-f5s-upstream): seq: upstream main ad125186b alone. top-ref-late (a top-level ref created after a 100,000-element array, given a fresh 100-element list N times; only the last list is live) with MPL.GC's counters, compiled with -default-type int64, N = 100,000 ($SRUNS4 runs per setting) and N = 1,000,000 ('long', $SLONG runs); 'plain program' is the same without the counters, compiled with no option. Each run under GNU time -v with nothing beside it, except 'two busy loops'. 'taskset' confines the program to the two CPUs named in the host row. Every run's line: runs/upstream.tsv."
fi
if part deep; then
  ev_compile "$AD12" deep.rel "$HERE/deep.mlb" || exit 1
  ev_compile "$AD12" deep.dbg "$HERE/deep.mlb" -debug-runtime true || exit 1
  DLIM=${DLIM:-60}
  for d in 1000 5000 20000 100000; do
    r=$((2000000 / d)); okv="^$((d * r))\$"
    urun "deep: release, depth $d" "$okv" "$DLIM" 0 "$EV_O/bin/deep.rel" @mpl procs 1 -- "$d" "$r"
    urun "deep: debug, depth $d, default heartbeat" "$okv" "$DLIM" 0 "$EV_O/bin/deep.dbg" @mpl procs 1 -- "$d" "$r"
    urun "deep: debug, depth $d, heartbeat-us 5000" "$okv" "$DLIM" 0 "$EV_O/bin/deep.dbg" @mpl procs 1 heartbeat-us 5000 -- "$d" "$r"
    urun "deep: debug, depth $d, heartbeat-us 50000" "$okv" "$DLIM" 0 "$EV_O/bin/deep.dbg" @mpl procs 1 heartbeat-us 50000 -- "$d" "$r"
  done
  dcell() { awk -F'\t' -v l="$1" -v lim="$DLIM" '$1 == l { if ($2 == 124) printf "not finished in %d s", lim; else if ($3 == "yes") printf "%d ms", $4; else printf "rc %s", $2; w = $11; sub(/^WALKED /, "", w); if (w != "") printf " (walked %s)", w }' "$UT"; }
  for d in 1000 5000 20000 100000; do
    ev_row_text "deep: depth $d ($((2000000 / d)) times)" "release $(dcell "deep: release, depth $d"); debug, default heartbeat: $(dcell "deep: debug, depth $d, default heartbeat"); debug, heartbeat-us 5000: $(dcell "deep: debug, depth $d, heartbeat-us 5000"); debug, heartbeat-us 50000: $(dcell "deep: debug, depth $d, heartbeat-us 50000")" "-"
  done
  ev_note "TEMPORARY (branch tmp-f5s-upstream): deep: upstream main ad125186b alone, at procs 1. deep.sml calls a function that recurses DEPTH frames deep (not a tail call) 2,000,000 / DEPTH times, so every row makes the same 2,000,000 calls; then prints MPL.GC.maxStackFramesWalkedForHeartbeat, which the runtime only counts with assertions on ('walked'). One run per cell, limit $DLIM s. release = the default runtime; debug = -debug-runtime true, at the default heartbeat period (500 microseconds) and with @mpl heartbeat-us 5000 and 50000."
fi
# TEMPORARY (branch tmp-f5s-fixes). The two prototypes against upstream main ad125186b, on the conditions that showed
# each problem (tmp-f5s-upstream), each run under GNU time -v, interleaved.
#   fixseq  seqfix = fork branch probe-seq-cc-late (a9a480bbe): in sequential code a thread waits for its collection
#           when the collector is behind on its heap. top-ref-late with the counters on ad12 and seqfix: 4 CPUs,
#           2 CPUs (taskset), procs 8, two busy loops, procs 1; 100,000 updates (FRUNS, 40) and 1,000,000 (FLONG,
#           20). The plain program's long run on both (for the issue's reproducer). The folder's stress test on
#           seqfix against MLton's output, alone and with two busy loops, and its debug runtime.
#   fixdbg  dbgfix = probe-debug-promo-walk (e460b0045): the debug runtime's stack walks on a budget. deep.sml by
#           depth at the default heartbeat on ad12 and dbgfix; and the folder's own debug rows at the default
#           heartbeat on fork PR 5 (f5ad) and on fork PR 5 with the prototype (f5ad-dbgfix).
# TEMPORARY (branch tmp-seqb-more). fixseq: version B of the collection-policy fix against upstream main
# ad125186b (ad12), interleaved: seqb = fork branch probe-seq-cc-b (791ff6086: in sequential code the thread always
# waits for its CC).
if part fixseq; then
  FRUNS=${FRUNS:-20}; FLONG=${FLONG:-10}; FB="ad12 seqb"
  SEQB=$(ev_mpl seqb) || exit 1
  for b in $FB; do
    case $b in ad12) m=$AD12 ;; seqb) m=$SEQB ;; esac
    ev_compile "$m" "late-stats.$b" "$HERE/top-ref-late-stats.mlb" -default-type int64 || exit 1
    ev_compile "$m" "late.$b" "$HERE/top-ref-late.mlb" || exit 1
    [ "$b" = ad12 ] && continue
    ev_compile "$m" "stress.$b" "$HERE/stress.mlb" -default-type int64 || exit 1
    ev_compile "$m" "stress.${b}dbg" "$HERE/stress.mlb" -default-type int64 -debug-runtime true || exit 1
  done
  for i in $(seq 1 "$FRUNS"); do
    for b in $FB; do
      S=$EV_O/bin/late-stats.$b
      urun "fixseq: $b, procs 4, 4 CPUs"           '^5050$' 300 0 "$S" @mpl procs 4 -- 100000
      urun "fixseq: $b, procs 4, 2 CPUs (taskset)" '^5050$' 300 0 taskset -c "$TWO" "$S" @mpl procs 4 -- 100000
      urun "fixseq: $b, procs 8, 4 CPUs"           '^5050$' 300 0 "$S" @mpl procs 8 -- 100000
      urun "fixseq: $b, procs 4, two busy loops"   '^5050$' 300 2 "$S" @mpl procs 4 -- 100000
      [ "$i" -le 10 ] && urun "fixseq: $b, procs 1" '^5050$' 300 0 "$S" @mpl procs 1 -- 100000
    done
  done
  for i in $(seq 1 "$FLONG"); do
    for b in $FB; do
      S=$EV_O/bin/late-stats.$b; P=$EV_O/bin/late.$b
      urun "fixseq: $b, long, procs 4, 4 CPUs"           '^5050$' 300 0 "$S" @mpl procs 4 -- 1000000
      urun "fixseq: $b, long, procs 4, 2 CPUs (taskset)" '^5050$' 300 0 taskset -c "$TWO" "$S" @mpl procs 4 -- 1000000
      urun "fixseq: $b, long, procs 8, 4 CPUs"           '^5050$' 300 0 "$S" @mpl procs 8 -- 1000000
      urun "fixseq: $b, long, procs 4, two busy loops"   '^5050$' 300 2 "$S" @mpl procs 4 -- 1000000
      urun "fixseq: $b, plain program, long, procs 4, 4 CPUs"           '^5050$' 300 0 "$P" @mpl procs 4 -- 1000000
      urun "fixseq: $b, plain program, long, procs 4, 2 CPUs (taskset)" '^5050$' 300 0 taskset -c "$TWO" "$P" @mpl procs 4 -- 1000000
      [ "$i" -le 5 ] && urun "fixseq: $b, long, procs 1" '^5050$' 300 0 "$S" @mpl procs 1 -- 1000000
    done
  done
  for l in "procs 1" "procs 4, 4 CPUs" "procs 4, 2 CPUs (taskset)" "procs 8, 4 CPUs" "procs 4, two busy loops" "long, procs 1" "long, procs 4, 4 CPUs" \
           "long, procs 4, 2 CPUs (taskset)" "long, procs 8, 4 CPUs" "long, procs 4, two busy loops" "plain program, long, procs 4, 4 CPUs" "plain program, long, procs 4, 2 CPUs (taskset)"; do
    for b in $FB; do ev_row_text "fixseq: $b, $l" "$(usum "fixseq: $b, $l")" "-"; done
  done
  ok_300="^$(cat "$HERE/ref-300.txt")\$"; ok_200="^$(cat "$HERE/ref-200.txt")\$"
  for i in 1 2 3; do
    for b in seqb; do
      urun "fixseq: stress 300 rounds, $b, procs 1" "$ok_300" 300 0 "$EV_O/bin/stress.$b" @mpl procs 1 -- 300
      urun "fixseq: stress 300 rounds, $b, procs 4" "$ok_300" 300 0 "$EV_O/bin/stress.$b" @mpl procs 4 -- 300
      urun "fixseq: stress 300 rounds, $b, procs 4, two busy loops" "$ok_300" 300 2 "$EV_O/bin/stress.$b" @mpl procs 4 -- 300
      urun "fixseq: stress 300 rounds, $b, procs 4, 2 CPUs (taskset)" "$ok_300" 300 0 taskset -c "$TWO" "$EV_O/bin/stress.$b" @mpl procs 4 -- 300
    done
  done
  for b in seqb; do
    urun "fixseq: stress 200 rounds, $b, debug runtime, heartbeat-us 50000, procs 2" "$ok_200" 300 0 "$EV_O/bin/stress.${b}dbg" @mpl procs 2 heartbeat-us 50000 -- 200
    urun "fixseq: stress 200 rounds, $b, debug runtime, heartbeat-us 50000, procs 4, two busy loops" "$ok_200" 300 2 "$EV_O/bin/stress.${b}dbg" @mpl procs 4 heartbeat-us 50000 -- 200
  done
  for b in seqb; do
    for l in "stress 300 rounds, $b, procs 1" "stress 300 rounds, $b, procs 4" "stress 300 rounds, $b, procs 4, two busy loops" "stress 300 rounds, $b, procs 4, 2 CPUs (taskset)" \
             "stress 200 rounds, $b, debug runtime, heartbeat-us 50000, procs 2" "stress 200 rounds, $b, debug runtime, heartbeat-us 50000, procs 4, two busy loops"; do
      ev_row_text "fixseq: $l" "$(usum "fixseq: $l")" "-"
    done
  done
  ev_note "TEMPORARY (branch tmp-seqb-more): fixseq: ad12 = upstream main ad125186b; seqb = fork branch probe-seq-cc-b (791ff6086), on it. top-ref-late with MPL.GC's counters (-default-type int64), $FRUNS runs per setting and build for 100,000 updates (10 at procs 1) and $FLONG for 1,000,000 ('long'; 5 at procs 1); 'plain program' is top-ref-late without the counters, compiled with no option. The stress rows are the folder's stress test on seqb: right means the same as MLton's output (ref-300.txt, ref-200.txt) with exit status 0, so no assertion in the debug rows."
fi
# TEMPORARY (branch tmp-seqb-more). bigheap: a large live structure at depth 1 (big-live.sml: LIVE_MB of 100-element
# lists kept in an array, then N = 2,000,000 fresh lists through a ref), on ad12 and seqb, at procs 4 on the 4 CPUs
# and at procs 1: version B makes the thread wait for each concurrent collection, which traces the live structure.
if part bigheap; then
  BRUNS=${BRUNS:-10}
  SEQB=${SEQB:-$(ev_mpl seqb)} || exit 1
  for b in ad12 seqb; do
    case $b in ad12) m=$AD12 ;; seqb) m=$SEQB ;; esac
    ev_compile "$m" "big.$b" "$HERE/big-live.mlb" -default-type int64 || exit 1
  done
  big_ok() { case $1 in 16) echo '^2477261050$' ;; 64) echo '^39230691050$' ;; 256) echo '^626046815450$' ;; esac; }
  for i in $(seq 1 "$BRUNS"); do
    for L in 16 64 256; do
      for b in ad12 seqb; do
        urun "bigheap: $b, live $L MB, procs 4" "$(big_ok $L)" 600 0 "$EV_O/bin/big.$b" @mpl procs 4 -- "$L" 2000000
        [ "$i" -le 3 ] && urun "bigheap: $b, live $L MB, procs 1" "$(big_ok $L)" 600 0 "$EV_O/bin/big.$b" @mpl procs 1 -- "$L" 2000000
      done
    done
  done
  for L in 16 64 256; do for p in 4 1; do for b in ad12 seqb; do
    ev_row_text "bigheap: $b, live $L MB, procs $p" "$(usum "bigheap: $b, live $L MB, procs $p")" "-"
  done; done; done
  ev_note "TEMPORARY (branch tmp-seqb-more): bigheap: big-live.sml (LIVE_MB of 100-element lists kept live in an array at depth 1, then 2,000,000 fresh 100-element lists through a ref; MPL.GC's counters), -default-type int64, on ad12 = upstream main ad125186b and seqb = fork branch probe-seq-cc-b (791ff6086), $BRUNS runs per size at procs 4 and 3 at procs 1, interleaved, nothing beside it. Times are wall clock of the whole program."
fi
if part fixdbg; then
  DBGFIX=$(ev_mpl dbgfix) || exit 1; F5AD=$(ev_mpl f5ad) || exit 1; F5ADD=$(ev_mpl f5ad-dbgfix) || exit 1
  ev_compile "$AD12" deep.rel "$HERE/deep.mlb" || exit 1
  ev_compile "$AD12" deep.dbg "$HERE/deep.mlb" -debug-runtime true || exit 1
  ev_compile "$DBGFIX" deep.fixdbg "$HERE/deep.mlb" -debug-runtime true || exit 1
  ev_compile "$DBGFIX" deep.fixrel "$HERE/deep.mlb" || exit 1
  ev_compile "$F5AD" stress.f5dbg "$HERE/stress.mlb" -default-type int64 -debug-runtime true || exit 1
  ev_compile "$F5ADD" stress.f5fixdbg "$HERE/stress.mlb" -default-type int64 -debug-runtime true || exit 1
  DLIM=${DLIM:-60}
  for d in 1000 5000 20000 100000 1000000; do
    r=$((2000000 / d)); okv="^$((d * r))\$"
    urun "fixdbg: release, ad12, depth $d" "$okv" "$DLIM" 0 "$EV_O/bin/deep.rel" @mpl procs 1 -- "$d" "$r"
    urun "fixdbg: release, dbgfix, depth $d" "$okv" "$DLIM" 0 "$EV_O/bin/deep.fixrel" @mpl procs 1 -- "$d" "$r"
    urun "fixdbg: debug, ad12, depth $d" "$okv" "$DLIM" 0 "$EV_O/bin/deep.dbg" @mpl procs 1 -- "$d" "$r"
    for i in 1 2 3; do urun "fixdbg: debug, dbgfix, depth $d" "$okv" "$DLIM" 0 "$EV_O/bin/deep.fixdbg" @mpl procs 1 -- "$d" "$r"; done
  done
  dcell() { awk -F'\t' -v l="$1" -v lim="$DLIM" '$1 == l { if (n++) printf ", "; if ($2 == 124) printf "not finished in %d s", lim; else if ($3 == "yes") printf "%d ms", $4; else printf "rc %s", $2; w = $11; sub(/^WALKED /, "", w); if (w != "") printf " (walked %s)", w }' "$UT"; }
  for d in 1000 5000 20000 100000 1000000; do
    ev_row_text "fixdbg: depth $d ($((2000000 / d)) times), default heartbeat" "release: ad12 $(dcell "fixdbg: release, ad12, depth $d"), dbgfix $(dcell "fixdbg: release, dbgfix, depth $d"); debug: ad12 $(dcell "fixdbg: debug, ad12, depth $d"); dbgfix $(dcell "fixdbg: debug, dbgfix, depth $d")" "-"
  done
  ok_200="^$(cat "$HERE/ref-200.txt")\$"
  for p in 1 2; do
    urun "fixdbg: stress 200 rounds, f5ad, debug runtime, default heartbeat, procs $p" "$ok_200" 120 0 "$EV_O/bin/stress.f5dbg" @mpl procs "$p" -- 200
    urun "fixdbg: stress 200 rounds, f5ad-dbgfix, debug runtime, default heartbeat, procs $p" "$ok_200" 300 0 "$EV_O/bin/stress.f5fixdbg" @mpl procs "$p" -- 200
  done
  for p in 1 2; do for b in f5ad f5ad-dbgfix; do
    l="fixdbg: stress 200 rounds, $b, debug runtime, default heartbeat, procs $p"
    ev_row_text "$l" "$(awk -F'\t' -v l="$l" '$1 == l { if ($2 == 124) printf "not finished (limit)"; else if ($3 == "yes") printf "the same as MLton, %d ms, %d MB", $4, $5; else printf "rc %s", $2 }' "$UT")" "-"
  done; done
  ev_note "TEMPORARY (branch tmp-f5s-fixes): fixdbg: ad12 = upstream main ad125186b; dbgfix = fork branch probe-debug-promo-walk (e460b0045) on it. deep.sml (a recursion DEPTH frames deep, 2,000,000 calls in all) at procs 1 and the default heartbeat period, limit $DLIM s; 'walked' is MPL.GC.maxStackFramesWalkedForHeartbeat (counted with assertions on). One run per cell, three of the dbgfix debug cell. The stress rows are the folder's debug rows at the default heartbeat period: f5ad = fork PR 5 on ad125186b (limit 120 s), f5ad-dbgfix = the same with the prototype (limit 300 s)."
fi
ev_finish
