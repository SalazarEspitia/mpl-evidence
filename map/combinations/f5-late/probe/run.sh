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
. "$HERE/../../common/lib.sh"
PARTS=${PARTS:-late}   # TEMPORARY (branch tmp-f5s-late): upstream main with the same garbage at depth 1, alone, with the sampler, and with busy loops
part() { case " $PARTS " in *" $1 "*) return 0 ;; esac; return 1; }
RUNS=${RUNS:-3}; SRUNS=${SRUNS:-2}
if [ -z "${P4:-}" ]; then if [ "$(ev_cores)" -ge 4 ]; then P4=4; else P4=3; fi; fi
LIMIT_MB=64   # the fix stays far below; main keeps every value (about 540 MB)

ev_init boot-depth0-chunk "The boot thread's depth-0 chunk: upstream main against fork PR 5"
MAIN=$(ev_mpl main) || exit 1
FIX=$(ev_mpl f5) || exit 1
if part peak4; then   # TEMPORARY (branch tmp-f5-peak)
  CALL=$(ev_mpl c-all) || exit 1; CREST=$(ev_mpl c-rest) || exit 1; FAD=$(ev_mpl f5ad) || exit 1   # not in BUILDS on tmp-f5-base
  ev_compile "$FAD" top-ref.fad "$HERE/top-ref.mlb" -default-type int64 || exit 1
  ev_compile "$CALL" top-ref.call "$HERE/top-ref.mlb" -default-type int64 || exit 1
  ev_compile "$CREST" top-ref.crest "$HERE/top-ref.mlb" -default-type int64 || exit 1
fi
if part base; then   # TEMPORARY (branch tmp-f5-base)
  BASEB=${BASEB:-mad fix f277 f278 f288 fad}
  for b in mad f277 f278 f288 fad; do
    case $b in mad) n=ad12 ;; f277) n=f5-277 ;; f278) n=f5-278 ;; f288) n=f5-288 ;; fad) n=f5ad ;; esac
    m=$(ev_mpl "$n") || exit 1
    ev_compile "$m" "top-ref.$b" "$HERE/top-ref.mlb" -default-type int64 || exit 1
  done
fi
if part probe || part designs; then   # TEMPORARY (branch tmp-f5-probe)
  for b in fad fadn d0a d0e d0o1; do
    case $b in fad) n=f5ad ;; fadn) n=fadn ;; d0a) n=d0-a ;; d0e) n=d0-e34 ;; d0o1) n=d0-o1 ;; esac
    if [ "$b" = fad ] || [ "$b" = fadn ]; then part probe || continue; else part designs || continue; fi
    m=$(ev_mpl "$n") || exit 1
    ev_compile "$m" "top-ref.$b" "$HERE/top-ref.mlb" -default-type int64 || exit 1
    case $b in fad|fadn) ev_compile "$m" "top-ref-stats.$b" "$HERE/top-ref-stats.mlb" -default-type int64 || exit 1 ;; esac
  done
  part probe && { ev_compile "$FIX" top-ref-stats.fix "$HERE/top-ref-stats.mlb" -default-type int64 || exit 1; }
fi
if part rate || part load; then   # TEMPORARY (branches tmp-f5s-rate, tmp-f5s-load)
  FAD=$(ev_mpl f5ad) || exit 1; FADN=$(ev_mpl fadn) || exit 1
  for b in main fix fad fadn; do
    case $b in main) m=$MAIN ;; fix) m=$FIX ;; fad) m=$FAD ;; fadn) m=$FADN ;; esac
    ev_compile "$m" "top-ref-stats.$b" "$HERE/top-ref-stats.mlb" -default-type int64 || exit 1
  done
  ev_compile "$FAD" top-ref.fad "$HERE/top-ref.mlb" -default-type int64 || exit 1
  ev_compile "$FAD" top-ref-work.fad "$HERE/top-ref-work.mlb" -default-type int64 || exit 1
fi
if part late; then   # TEMPORARY (branch tmp-f5s-late)
  AD12=$(ev_mpl ad12) || exit 1; FAD=$(ev_mpl f5ad) || exit 1
  for b in main ad12 fad; do
    case $b in main) m=$MAIN ;; ad12) m=$AD12 ;; fad) m=$FAD ;; esac
    ev_compile "$m" "top-ref-late-stats.$b" "$HERE/top-ref-late-stats.mlb" -default-type int64 || exit 1
  done
fi
for b in main fix; do
  m=$MAIN; [ $b = fix ] && m=$FIX
  ev_compile "$m" "top-ref.$b" "$HERE/top-ref.mlb" -default-type int64 || exit 1
  part stress && { ev_compile "$m" "stress.$b" "$HERE/stress.mlb" -default-type int64 || exit 1; }
done
part stress && { ev_compile "$FIX" stress.fixdbg "$HERE/stress.mlb" -default-type int64 -debug-runtime true || exit 1; }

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
  for p in 1 2; do
    for i in $(seq 1 "$SRUNS"); do ev_run "stress 200 rounds, fix, debug runtime, procs $p" "$ok_200" "$EV_O/bin/stress.fixdbg" @mpl procs "$p" -- 200; done
    ev_row "stress 200 rounds, fix, debug runtime, procs $p" "the same as MLton, no assertion (Linux: procs 1, 2, 4)"
  done
  ev_note "stress: the fork PR's stress test (a growing live structure at the top level, refs and arrays updated with fresh data, par phases reading it), \`stress N\`, against the reference output for N (ref-N.txt, MLton's, from the owner's repro/cases/fork5); $SRUNS runs per row. A wrong result here would mean the fix lost an object it moved."
fi
# TEMPORARY (branch tmp-f5-peak): top-ref's peak memory at procs 4, fork PR 5 alone (fix) against combo-all and
# combo-rest, PRUNS runs each (30), interleaved: combo-all reached 289 MB in one run of three on x86-64 (CI
# 2026-12-05), where fork PR 5 alone has stayed at or under 39 MB on CI.
if part peak4; then
  PRUNS=${PRUNS:-30}
  for i in $(seq 1 "$PRUNS"); do
    for b in fix fad call crest; do ev_run "peak4: top-ref, $b, procs $P4" '^5050$' "$EV_O/bin/top-ref.$b" @mpl procs "$P4" -- 100000; done
  done
  for b in fix fad call crest; do
    ev_row "peak4: top-ref, $b, procs $P4" "right (5050)"
    r="peak4: top-ref, $b, procs $P4"
    st=$(awk -F'\t' -v r="$r" '$1 == r { print $5 + 0 }' "$EV_O/runs.tsv" | sort -n | awk '{ v[NR] = $1; if ($1 > 64) big++ } END { printf "median %s MB, largest %s MB, over 64 MB in %d of %d", v[int((NR + 1) / 2)], v[NR], big + 0, NR }')
    ev_row_text "peak4: top-ref peak memory, $b, procs $P4" "$st" "-"
  done
  ev_note "TEMPORARY (branch tmp-f5-peak): top-ref 100000 at procs $P4, $PRUNS runs per build, interleaved: fix = fork PR 5 alone (f5, on upstream main 5677a3830); fad = fork PR 5 merged onto ad125186b (the combinations' base); call = combo-all 2127d8211 (27 open fork PRs on ad125186b); crest = combo-rest bfaa2be05 (16 PRs outside group 1)."
fi
# TEMPORARY (branch tmp-f5-base): on one x86-64 runner (an AWS host, CI 2026-12-05) fork PR 5 merged onto
# ad125186b had median peaks at procs 4 7 to 9 times fork PR 5's on 5677a3830; on an Azure host and on the Mac it
# didn't. Fork PR 5 merged onto each upstream step in between, with both mains, BRUNS runs each (30), interleaved;
# the host's details (CPU, transparent huge pages); and, when sudo works and THP isn't "never", the same again with
# THP set to "never" (restored after; THPPASS=1, off since the first runs showed no effect). Second step: 40 runs,
# without the 5677a3830 main, dispatched four times to reach Intel hosts, where the first runs showed a step at PR 278.
if part base; then
  BRUNS=${BRUNS:-40}
  ln -sf top-ref.main "$EV_O/bin/top-ref.m56"
  thp() { cat /sys/kernel/mm/transparent_hugepage/enabled 2>/dev/null | sed 's/.*\[\(.*\)\].*/\1/'; }
  thpd() { cat /sys/kernel/mm/transparent_hugepage/defrag 2>/dev/null | sed 's/.*\[\(.*\)\].*/\1/'; }
  cpu=$(awk -F': ' '/^model name/ { print $2; exit }' /proc/cpuinfo 2>/dev/null)
  [ -z "$cpu" ] && cpu=$(lscpu 2>/dev/null | awk -F': *' '/^Model name/ { print $2; exit }')
  mem=$(awk '/^MemTotal/ { printf "%d MB", $2 / 1024 }' /proc/meminfo 2>/dev/null)
  ev_row_text "base: host" "$(uname -r); $cpu; $(ev_cores) cores; $mem; THP enabled ${THP0:=$(thp)}, defrag $(thpd)" "-"
  basepass() {   # basepass TAG
    for i in $(seq 1 "$BRUNS"); do
      for b in $BASEB; do ev_run "base$1: top-ref, $b, procs $P4" '^5050$' "$EV_O/bin/top-ref.$b" @mpl procs "$P4" -- 100000; done
    done
    for b in $BASEB; do
      r="base$1: top-ref, $b, procs $P4"
      ev_row "$r" "right (5050)"
      st=$(awk -F'\t' -v r="$r" '$1 == r { print $5 + 0 }' "$EV_O/runs.tsv" | sort -n | awk '{ v[NR] = $1; if ($1 > 64) big++ } END { printf "median %s MB, largest %s MB, over 64 MB in %d of %d", v[int((NR + 1) / 2)], v[NR], big + 0, NR }')
      ms=$(awk -F'\t' -v r="$r" '$1 == r { print $3 + 0 }' "$EV_O/runs.tsv" | sort -n | awk '{ v[NR] = $1 } END { print v[int((NR + 1) / 2)] }')
      ev_row_text "base$1: top-ref peak memory, $b, procs $P4" "$st; median $ms ms" "-"
    done
  }
  basepass ""
  # PR 280's step changes only the compiler (ref-flatten.fun): is top-ref's binary the same?
  if cmp -s "$EV_O/bin/top-ref.f288" "$EV_O/bin/top-ref.fad"; then same=identical; else same="different ($(cmp "$EV_O/bin/top-ref.f288" "$EV_O/bin/top-ref.fad" 2>&1 | head -1))"; fi
  ev_row_text "base: top-ref binary, f288 against fad" "$same; sizes $(wc -c < "$EV_O/bin/top-ref.f288") and $(wc -c < "$EV_O/bin/top-ref.fad")" "-"
  if [ "${THPPASS:-0}" = 1 ] && [ -n "$THP0" ] && [ "$THP0" != never ] && sudo -n true 2>/dev/null; then
    if echo never | sudo -n tee /sys/kernel/mm/transparent_hugepage/enabled >/dev/null; then
      ev_row_text "base-thpnever: host" "THP enabled $(thp), defrag $(thpd)" "-"
      basepass "-thpnever"
      echo "$THP0" | sudo -n tee /sys/kernel/mm/transparent_hugepage/enabled >/dev/null
    fi
  fi
  ev_note "TEMPORARY (branch tmp-f5-base): top-ref 100000 at procs $P4, $BRUNS runs per build, interleaved. m56 = upstream main 5677a3830; mad = upstream main ad125186b; fix = fork PR 5 (on 5677a3830); f277, f278, f288 = fork PR 5 merged onto upstream 300aaf276 (PR 277's merge), 8fc581924 (PR 278's), a42a06de9 (PR 288's, after PR 289's, which changes no runtime code); fad = fork PR 5 merged onto ad125186b (PR 280's). base-thpnever: the same with transparent huge pages set to never."
fi
# TEMPORARY (branch tmp-f5-probe). probe: (1) MPL's counters at exit (top-ref-stats: local and concurrent
# collections, bytes they reclaimed, heap size, suspects) for fork PR 5 alone (fix), on ad125186b (fad) and on
# ad125186b without upstream PR 278 (fadn), split into runs above and at most 64 MB; (3) plain top-ref for fad and
# fadn alongside (does the stats line change the peaks?). designs: top-ref on the three root-heap designs (issue 115),
# without fork PR 5.
if part probe; then
  PBRUNS=${PBRUNS:-40}
  for i in $(seq 1 "$PBRUNS"); do
    for b in s.fix s.fad s.fadn p.fad p.fadn; do
      case $b in s.*) bin=top-ref-stats.${b#s.} ;; p.*) bin=top-ref.${b#p.} ;; esac
      ev_run "probe: $b, procs $P4" '^5050$' "$EV_O/bin/$bin" @mpl procs "$P4" -- 100000
    done
  done
  pst() {   # pst ROW: the row's runs' peak and the stats line, one line per run
    local r=$1 k=0 f pk
    awk -F'\t' -v r="$r" '$1 == r { print $5 + 0 }' "$EV_O/runs.tsv" | while read -r pk; do
      k=$((k + 1)); f=$EV_O/runs/$(echo "$r" | tr -c 'A-Za-z0-9._\n-' '_').$k.txt
      echo "$pk $(grep -a -m1 '^STATS ' "$f" 2>/dev/null)"
    done
  }
  for b in s.fix s.fad s.fadn p.fad p.fadn; do
    r="probe: $b, procs $P4"
    ev_row "$r" "right (5050)"
    st=$(awk -F'\t' -v r="$r" '$1 == r { print $5 + 0 }' "$EV_O/runs.tsv" | sort -n | awk '{ v[NR] = $1; if ($1 > 64) big++ } END { printf "median %s MB, largest %s MB, over 64 MB in %d of %d", v[int((NR + 1) / 2)], v[NR], big + 0, NR }')
    ev_row_text "probe: peak memory, $b, procs $P4" "$st" "-"
    case $b in s.*)
      pst "$r" > "$EV_O/runs/probe-stats.${b#s.}.txt"
      for g in high low; do
        sum=$(awk -v g=$g '{ hi = ($1 > 64); if ((g == "high") != hi) next; n++; for (i = 3; i <= NF; i++) { split($i, kv, "="); a[kv[1]] = a[kv[1]] " " kv[2] } }
          END { if (!n) { print "no runs"; exit } printf "%d runs;", n; m = split("lgc lgcMB cc ccMB heapMB susp suspclr", ks, " ");
            for (j = 1; j <= m; j++) { c = split(substr(a[ks[j]], 2), v, " "); for (x = 1; x <= c; x++) for (y = x + 1; y <= c; y++) if (v[y] + 0 < v[x] + 0) { t = v[x]; v[x] = v[y]; v[y] = t }
              printf " %s %s-%s (median %s)", ks[j], v[1], v[c], v[int((c + 1) / 2)] } }' "$EV_O/runs/probe-stats.${b#s.}.txt")
        ev_row_text "probe: counters, $b, runs $( [ $g = high ] && echo 'above 64 MB' || echo 'at most 64 MB')" "$sum" "-"
      done ;;
    esac
  done
  ev_note "TEMPORARY (branch tmp-f5-probe): probe: top-ref 100000 at procs $P4, $PBRUNS runs per build, interleaved. s.* = top-ref-stats (top-ref, then MPL.GC's counters: lgc local collections, lgcMB bytes they reclaimed, cc concurrent collections, ccMB bytes they reclaimed, heapMB heap size at exit, susp/suspclr suspects marked and cleared); p.* = plain top-ref. fix = fork PR 5 (on 5677a3830); fad = fork PR 5 on ad125186b; fadn = the same without upstream PR 278 (its two commits reverted; fork branch probe-f5ad-no278 8304962e7). Each run's counters: runs/probe-stats.*.txt."
fi
if part designs; then
  for p in 1 "$P4"; do
    n=5; [ "$p" = 1 ] || n=15
    for i in $(seq 1 "$n"); do
      for b in main d0a d0e d0o1; do ev_run "designs: top-ref, $b, procs $p" '^5050$' "$EV_O/bin/top-ref.$b" @mpl procs "$p" -- 100000; done
    done
    for b in main d0a d0e d0o1; do
      r="designs: top-ref, $b, procs $p"
      ev_row "$r" "right (5050)"
      st=$(awk -F'\t' -v r="$r" '$1 == r { print $5 + 0 }' "$EV_O/runs.tsv" | sort -n | awk '{ v[NR] = $1; if ($1 > 64) big++ } END { printf "median %s MB, largest %s MB, over 64 MB in %d of %d", v[int((NR + 1) / 2)], v[NR], big + 0, NR }')
      ev_row_text "designs: peak memory, $b, procs $p" "$st" "-"
    done
  done
  ev_note "TEMPORARY (branch tmp-f5-probe): designs: top-ref 100000, 5 runs per build at procs 1 and 15 at procs $P4, interleaved, without fork PR 5: main = upstream 5677a3830; d0a = design A (fork PR 23, a5113860b); d0e = design E (fork PR 34, 21f186164); d0o1 = option 1 (fork PR 35, 3e1420b2a); each on 5677a3830."
fi
# TEMPORARY (branch tmp-f5s-rate). The first probe's counters program stopped at MPL.GC.currentHeapSize (it raises
# NotYetImplemented), so there were peaks but no counters. Here, each run with GNU time's full report (rate.tsv):
#   rate   top-ref-stats (corrected) on fix, fad and fadn, RRUNS (40) each at procs 4, interleaved, and 5 of main:
#          the counters of the runs above and at most 64 MB, the collections' time over the wall time, and the heap
#          size and time per collection
#   work   top-ref-work on fad, K = 0, 2, 4, 8, 16 units of work without allocation after each update, WRUNS (20)
#          each: does a slower program stay low?
#   procs  top-ref on fad at procs 2, 3, 4 and 8, WRUNS each: does it depend on the processors beside the two that
#          run the program and the collection?
if part rate; then
  RRUNS=${RRUNS:-40}; WRUNS=${WRUNS:-20}
  RT=$EV_O/runs/rate.tsv; mkdir -p "$EV_O/runs"
  printf 'label\trc\tright\tms\tpeak_mb\tuser_s\tsys_s\tvol_cs\tinvol_cs\tminflt\tstats\n' > "$RT"
  # rrun LABEL OK cmd...: one run under GNU time -v; a line in rate.tsv
  rrun() { local lab=$1 ok=$2; shift 2
    local f=$EV_O/runs/rate.out tf=$EV_O/runs/rate.time t0 t1 rc right=no
    rm -f "$tf"
    t0=$(date +%s%N); /usr/bin/time -v -o "$tf" timeout 300 "$@" > "$f" 2>&1 < /dev/null; rc=$?; t1=$(date +%s%N)
    [ $rc = 0 ] && grep -a -q -E "$ok" "$f" && right=yes
    printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$lab" "$rc" "$right" "$(( (t1 - t0) / 1000000 ))" \
      "$(awk -F': ' '/Maximum resident set size/ { m = $2 } /User time/ { u = $2 } /System time/ { s = $2 }
          /Voluntary context switches/ { v = $2 } /Involuntary context switches/ { i = $2 } /Minor .*page faults/ { f = $2 }
          END { printf "%d\t%s\t%s\t%d\t%d\t%d", (m + 1023) / 1024, u + 0, s + 0, v, i, f }' "$tf" 2>/dev/null)" \
      "$(grep -a -m1 '^STATS ' "$f" | cut -c7-)" >> "$RT"
    [ $right = yes ] || cp "$f" "$EV_O/runs/rate-failed.$(wc -l < "$RT" | tr -d ' ').txt"
    rm -f "$f" "$tf"; }
  # rsum LABEL: the label's peaks and times in one line
  rsum() { local ms
    awk -F'\t' -v l="$1" '$1 == l { print $5 + 0, $4 + 0, $3 }' "$RT" | sort -n > "$EV_O/runs/.s"
    ms=$(awk '{ print $2 }' "$EV_O/runs/.s" | sort -n | awk '{ v[NR] = $1 } END { print v[int((NR + 1) / 2)] }')
    awk -v ms="$ms" '{ v[NR] = $1; if ($1 > 64) big++; if ($3 == "yes") ok++ }
      END { if (!NR) { print "no runs"; exit }
        printf "%d right of %d; median %d MB, largest %d MB, over 64 MB in %d of %d; median %d ms", ok, NR, v[int((NR + 1) / 2)], v[NR], big + 0, NR, ms }' "$EV_O/runs/.s"
    rm -f "$EV_O/runs/.s"; }
  # rsplit LABEL high|low: the times and counters of the label's runs above / at most 64 MB (means; counters as
  # lowest-highest (mean))
  rsplit() { awk -F'\t' -v l="$1" -v g="$2" '
      $1 == l { big = ($5 + 0 > 64); if ((g == "high") != big) next
        n++; ms += $4; us += $6; sy += $7; vc += $8; ic += $9; mf += $10
        m = split($11, kv, " "); split("", r)
        for (i = 1; i <= m; i++) { split(kv[i], x, "="); k = x[1]; v = x[2] + 0; s[k] += v; r[k] = v
          if (!(k in lo)) { ks[++nk] = k; lo[k] = v; hi[k] = v }
          if (v < lo[k]) lo[k] = v
          if (v > hi[k]) hi[k] = v }
        if ($4 + 0 > 0) busy += r["ccus"] / ($4 * 1000)
        if (r["cc"] > 0) { scope += r["ccscopeMB"] / r["cc"]; each += r["ccus"] / r["cc"]; nc++ } }
      END { if (!n) { print "no runs"; exit }
        printf "%d runs; %d ms, user %.3f s, system %.3f s, context switches %d voluntary and %d involuntary, minor faults %d", n, ms / n, us / n, sy / n, vc / n, ic / n, mf / n
        printf "; collection time over wall time %.2f", busy / n
        if (nc) printf "; per collection %.1f MB given, %d us", scope / nc, each / nc
        printf ";"
        for (j = 1; j <= nk; j++) printf " %s %d-%d (%.1f)", ks[j], lo[ks[j]], hi[ks[j]], s[ks[j]] / n }' "$RT"; }
  cpu=$(awk -F': ' '/^model name/ { print $2; exit }' /proc/cpuinfo 2>/dev/null)
  [ -z "$cpu" ] && cpu=$(lscpu 2>/dev/null | awk -F': *' '/^Model name/ { print $2; exit }')
  { uname -a; echo; lscpu; echo; lscpu -e; } > "$EV_O/runs/host.txt" 2>&1
  topo=$(lscpu -p=CPU,CORE,SOCKET 2>/dev/null | grep -v '^#' | awk -F, 'NF >= 2 { c[$3 ":" $2]++ } END { n = 0; t = 0; for (k in c) { n++; if (c[k] > t) t = c[k] } printf "%d cores, up to %d thread(s) each", n, t }')
  ev_row_text "rate: host" "$(uname -r); ${cpu:-?}; $(ev_cores) CPUs ($topo); $(awk '/^MemTotal/ { printf "%d MB", $2 / 1024 }' /proc/meminfo 2>/dev/null); hypervisor $(lscpu 2>/dev/null | awk -F': *' '/^Hypervisor vendor/ { print $2; exit }')" "-"
  for i in $(seq 1 "$RRUNS"); do
    for b in fix fad fadn; do rrun "s.$b" '^5050$' "$EV_O/bin/top-ref-stats.$b" @mpl procs "$P4" -- 100000; done
    [ "$i" -le 5 ] && rrun "s.main" '^5050$' "$EV_O/bin/top-ref-stats.main" @mpl procs "$P4" -- 100000
  done
  for b in main fix fad fadn; do
    ev_row_text "rate: top-ref-stats, $b, procs $P4" "$(rsum "s.$b")" "-"
    ev_row_text "rate: $b, runs above 64 MB" "$(rsplit "s.$b" high)" "-"
    ev_row_text "rate: $b, runs at most 64 MB" "$(rsplit "s.$b" low)" "-"
  done
  for i in $(seq 1 "$WRUNS"); do
    for k in 0 2 4 8 16; do rrun "work.$k" '^5050$' "$EV_O/bin/top-ref-work.fad" @mpl procs "$P4" -- 100000 "$k"; done
    for p in 2 3 4 8; do rrun "procs.$p" '^5050$' "$EV_O/bin/top-ref.fad" @mpl procs "$p" -- 100000; done
  done
  for k in 0 2 4 8 16; do ev_row_text "work: top-ref-work, fad, $k units, procs $P4" "$(rsum "work.$k")" "-"; done
  for p in 2 3 4 8; do ev_row_text "procs: top-ref, fad, procs $p" "$(rsum "procs.$p")" "-"; done
  ev_note "TEMPORARY (branch tmp-f5s-rate): rate: top-ref-stats 100000 at procs $P4, $RRUNS runs per build (5 of main), interleaved, each under GNU time -v; every run's line is in runs/rate.tsv and the host's lscpu in runs/host.txt. Builds: main = upstream 5677a3830; fix = fork PR 5 (on 5677a3830); fad = fork PR 5 on ad125186b; fadn = the same without upstream PR 278 (fork branch probe-f5ad-no278 8304962e7). Counters (MPL.GC, at exit): allocMB bytes allocated; lgc, lgcMB, lgcus local collections, bytes reclaimed, time in microseconds; cc, ccMB, ccscopeMB, ccus concurrent collections finished, bytes reclaimed, the heap sizes they were given, time; ccprocs, ccmaxproc processors that finished one, and the most by one; susp, suspclr suspects marked and cleared. work: top-ref-work on fad, K units of work without allocation after each update (one unit is 64 rounds of multiply, shift and xor), $WRUNS runs per K. procs: top-ref on fad at procs 2, 3, 4 and 8, $WRUNS runs each."
fi
# TEMPORARY (branch tmp-f5s-load). In tmp-f5s-rate's runs, started without anything beside them, fork PR 5's peak at
# procs 4 was 9 MB in 479 of 480 runs on four Azure AMD hosts, where the folder's own runs (ev_run) had 2-4 of 40
# above 64 MB twenty minutes earlier; the one high run had 257 involuntary context switches against 12; and procs 8
# on the 4 CPUs had 1-2 of 20 above 64 MB. ev_run samples the program's memory while it runs (ps and pgrep every
# 0.2 s, the first sample right at the start). Is the spread what happens when something else takes a CPU? The same
# program, top-ref-stats at procs 4 on fad and fadn (and fix for the first two), LRUNS (40) runs each, interleaved:
#   quiet    nothing beside it (as tmp-f5s-rate)
#   sampler  lib.sh's memory sampling beside it, as ev_run does
#   load1    one busy loop beside it        load2    two busy loops
# and top-ref on fad through ev_run itself (evrun), to tie this to the folder's earlier tables. The host row has the
# share of CPU time the hypervisor took (steal, from /proc/stat) over the part.
if part load || part late; then
  LRUNS=${LRUNS:-40}
  RT=$EV_O/runs/load.tsv; mkdir -p "$EV_O/runs"
  printf 'label\trc\tright\tms\tpeak_mb\tuser_s\tsys_s\tvol_cs\tinvol_cs\tminflt\tstats\n' > "$RT"
  # lrun MODE LABEL OK cmd...: one run under GNU time -v; a line in load.tsv
  lrun() { local mode=$1 lab=$2 ok=$3; shift 3
    local f=$EV_O/runs/load.out tf=$EV_O/runs/load.time t0 t1 rc right=no pid lp="" k=0 nload=0
    rm -f "$tf"
    case $mode in load1) nload=1 ;; load2) nload=2 ;; esac
    while [ "$k" -lt "$nload" ]; do sh -c 'while :; do :; done' & lp="$lp $!"; k=$((k + 1)); done
    t0=$(date +%s%N)
    /usr/bin/time -v -o "$tf" timeout 300 "$@" > "$f" 2>&1 < /dev/null & pid=$!
    if [ "$mode" = sampler ]; then
      while kill -0 "$pid" 2>/dev/null; do
        ev_mem "$(echo $pid $(ev__tree "$pid") | tr ' ' ',')" > /dev/null
        sleep "$EV_POLL"
      done
    fi
    wait "$pid"; rc=$?; t1=$(date +%s%N)
    for k in $lp; do kill "$k" 2>/dev/null; wait "$k" 2>/dev/null; done
    [ $rc = 0 ] && grep -a -q -E "$ok" "$f" && right=yes
    printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$lab" "$rc" "$right" "$(( (t1 - t0) / 1000000 ))" \
      "$(awk -F': ' '/Maximum resident set size/ { m = $2 } /User time/ { u = $2 } /System time/ { s = $2 }
          /Voluntary context switches/ { v = $2 } /Involuntary context switches/ { i = $2 } /Minor .*page faults/ { f = $2 }
          END { printf "%d\t%s\t%s\t%d\t%d\t%d", (m + 1023) / 1024, u + 0, s + 0, v, i, f }' "$tf" 2>/dev/null)" \
      "$(grep -a -m1 '^STATS ' "$f" | cut -c7-)" >> "$RT"
    [ $right = yes ] || cp "$f" "$EV_O/runs/load-failed.$(wc -l < "$RT" | tr -d ' ').txt"
    rm -f "$f" "$tf"; }
  lsum() { local ms
    awk -F'\t' -v l="$1" '$1 == l { print $5 + 0, $4 + 0, $3 }' "$RT" | sort -n > "$EV_O/runs/.s"
    ms=$(awk '{ print $2 }' "$EV_O/runs/.s" | sort -n | awk '{ v[NR] = $1 } END { print v[int((NR + 1) / 2)] }')
    awk -v ms="$ms" '{ v[NR] = $1; if ($1 > 64) big++; if ($1 > 16) mid++; if ($3 == "yes") ok++ }
      END { if (!NR) { print "no runs"; exit }
        printf "%d right of %d; median %d MB, largest %d MB, over 16 MB in %d, over 64 MB in %d of %d; median %d ms", ok, NR, v[int((NR + 1) / 2)], v[NR], mid + 0, big + 0, NR, ms }' "$EV_O/runs/.s"
    rm -f "$EV_O/runs/.s"; }
  lsplit() { awk -F'\t' -v l="$1" -v g="$2" '
      $1 == l { big = ($5 + 0 > 64); if ((g == "high") != big) next
        n++; ms += $4; us += $6; sy += $7; vc += $8; ic += $9; mf += $10
        m = split($11, kv, " "); split("", r)
        for (i = 1; i <= m; i++) { split(kv[i], x, "="); k = x[1]; v = x[2] + 0; s[k] += v; r[k] = v
          if (!(k in lo)) { ks[++nk] = k; lo[k] = v; hi[k] = v }
          if (v < lo[k]) lo[k] = v
          if (v > hi[k]) hi[k] = v }
        if ($4 + 0 > 0) busy += r["ccus"] / ($4 * 1000)
        if (r["cc"] > 0) { scope += r["ccscopeMB"] / r["cc"]; each += r["ccus"] / r["cc"]; nc++ } }
      END { if (!n) { print "no runs"; exit }
        printf "%d runs; %d ms, user %.3f s, system %.3f s, context switches %d voluntary and %d involuntary, minor faults %d", n, ms / n, us / n, sy / n, vc / n, ic / n, mf / n
        printf "; collection time over wall time %.2f", busy / n
        if (nc) printf "; per collection %.1f MB given, %d us", scope / nc, each / nc
        printf ";"
        for (j = 1; j <= nk; j++) if (ks[j] == "cc" || ks[j] == "ccMB" || ks[j] == "ccus" || ks[j] == "lgc" || ks[j] == "ccmaxproc") printf " %s %d-%d (%.1f)", ks[j], lo[ks[j]], hi[ks[j]], s[ks[j]] / n }' "$RT"; }
  cpu=$(awk -F': ' '/^model name/ { print $2; exit }' /proc/cpuinfo 2>/dev/null)
  [ -z "$cpu" ] && cpu=$(lscpu 2>/dev/null | awk -F': *' '/^Model name/ { print $2; exit }')
  { uname -a; echo; lscpu; echo; lscpu -e; } > "$EV_O/runs/host.txt" 2>&1
  topo=$(lscpu -p=CPU,CORE,SOCKET 2>/dev/null | grep -v '^#' | awk -F, 'NF >= 2 { c[$3 ":" $2]++ } END { n = 0; t = 0; for (k in c) { n++; if (c[k] > t) t = c[k] } printf "%d cores, up to %d thread(s) each", n, t }')
  if part load; then
  st0=$(awk '/^cpu / { print $2 + $3 + $4 + $5 + $6 + $7 + $8 + $9, $9 }' /proc/stat)
  for i in $(seq 1 "$LRUNS"); do
    for mode in quiet sampler load1 load2; do
      for b in fad fadn; do lrun $mode "$mode.$b" '^5050$' "$EV_O/bin/top-ref-stats.$b" @mpl procs "$P4" -- 100000; done
      case $mode in quiet|sampler) lrun $mode "$mode.fix" '^5050$' "$EV_O/bin/top-ref-stats.fix" @mpl procs "$P4" -- 100000 ;; esac
    done
    ev_run "load: top-ref, fad, procs $P4, through ev_run" '^5050$' "$EV_O/bin/top-ref.fad" @mpl procs "$P4" -- 100000
  done
  st1=$(awk '/^cpu / { print $2 + $3 + $4 + $5 + $6 + $7 + $8 + $9, $9 }' /proc/stat)
  steal=$(echo "$st0 $st1" | awk '{ d = $3 - $1; printf "%.2f%%", (d > 0 ? 100 * ($4 - $2) / d : 0) }')
  ev_row_text "load: host" "$(uname -r); ${cpu:-?}; $(ev_cores) CPUs ($topo); hypervisor $(lscpu 2>/dev/null | awk -F': *' '/^Hypervisor vendor/ { print $2; exit }'); steal over the part $steal" "-"
  for mode in quiet sampler load1 load2; do
    for b in fix fad fadn; do
      [ $b = fix ] && { [ $mode = load1 ] || [ $mode = load2 ]; } && continue
      ev_row_text "load: $mode, $b, procs $P4" "$(lsum "$mode.$b")" "-"
      ev_row_text "load: $mode, $b, runs above 64 MB" "$(lsplit "$mode.$b" high)" "-"
      ev_row_text "load: $mode, $b, runs at most 64 MB" "$(lsplit "$mode.$b" low)" "-"
    done
  done
  r="load: top-ref, fad, procs $P4, through ev_run"
  ev_row "$r" "right (5050)"
  ev_row_text "load: peak memory, fad, through ev_run" "$(awk -F'\t' -v r="$r" '$1 == r { print $5 + 0 }' "$EV_O/runs.tsv" | sort -n | awk '{ v[NR] = $1; if ($1 > 64) big++; if ($1 > 16) mid++ } END { printf "median %s MB, largest %s MB, over 16 MB in %d, over 64 MB in %d of %d", v[int((NR + 1) / 2)], v[NR], mid + 0, big + 0, NR }')" "-"
  ev_note "TEMPORARY (branch tmp-f5s-load): load: top-ref-stats 100000 at procs $P4, $LRUNS runs per mode and build, interleaved, each under GNU time -v (runs/load.tsv; the host's lscpu in runs/host.txt). Modes: quiet = nothing beside the program; sampler = lib.sh's memory sampling loop beside it (ev_mem on the process tree every $EV_POLL s, as ev_exec does); load1, load2 = one or two busy shell loops beside it. Builds: fix = fork PR 5 (on 5677a3830); fad = fork PR 5 on ad125186b; fadn = the same without upstream PR 278. The last rows are plain top-ref on fad through ev_run, as in the folder's earlier tables. Counters as in tmp-f5s-rate (cc, ccMB, ccus: concurrent collections finished, MB reclaimed, microseconds; lgc local collections; ccmaxproc the most collections by one processor)."
  fi
  # TEMPORARY (branch tmp-f5s-late). tmp-f5s-load: fork PR 5's peak at procs 4 is 9 MB with nothing beside the
  # program and spreads to hundreds of MB with the sampler or busy loops beside it. Is that fork PR 5's, or what
  # upstream's concurrent collection of a sequential program does when it has to share the CPUs? top-ref-late has
  # the same garbage at depth 1 on upstream main (the ref is created after a large array), so upstream collects it
  # without fork PR 5. The same four modes on upstream main 5677a3830 (main), upstream main ad125186b (ad12) and
  # fork PR 5 on ad125186b (fad), LRUNS runs each, interleaved.
  if part late; then
    st0=$(awk '/^cpu / { print $2 + $3 + $4 + $5 + $6 + $7 + $8 + $9, $9 }' /proc/stat)
    for i in $(seq 1 "$LRUNS"); do
      for mode in quiet sampler load1 load2; do
        for b in main ad12 fad; do lrun $mode "late.$mode.$b" '^5050$' "$EV_O/bin/top-ref-late-stats.$b" @mpl procs "$P4" -- 100000; done
      done
    done
    st1=$(awk '/^cpu / { print $2 + $3 + $4 + $5 + $6 + $7 + $8 + $9, $9 }' /proc/stat)
    steal=$(echo "$st0 $st1" | awk '{ d = $3 - $1; printf "%.2f%%", (d > 0 ? 100 * ($4 - $2) / d : 0) }')
    ev_row_text "late: host" "$(uname -r); ${cpu:-?}; $(ev_cores) CPUs ($topo); hypervisor $(lscpu 2>/dev/null | awk -F': *' '/^Hypervisor vendor/ { print $2; exit }'); steal over the part $steal" "-"
    for mode in quiet sampler load1 load2; do
      for b in main ad12 fad; do
        ev_row_text "late: $mode, $b, procs $P4" "$(lsum "late.$mode.$b")" "-"
        ev_row_text "late: $mode, $b, runs above 64 MB" "$(lsplit "late.$mode.$b" high)" "-"
        ev_row_text "late: $mode, $b, runs at most 64 MB" "$(lsplit "late.$mode.$b" low)" "-"
      done
    done
    ev_note "TEMPORARY (branch tmp-f5s-late): late: top-ref-late-stats 100000 (top-ref with the ref created after a 100,000-element array, then MPL.GC's counters) at procs $P4, $LRUNS runs per mode and build, interleaved, each under GNU time -v (runs/load.tsv). Modes as in tmp-f5s-load: quiet, sampler (lib.sh's memory sampling beside the program), load1 and load2 (one or two busy loops beside it). Builds: main = upstream 5677a3830; ad12 = upstream ad125186b; fad = fork PR 5 on ad125186b."
  fi
fi
ev_finish
