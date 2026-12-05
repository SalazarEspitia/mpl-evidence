#!/usr/bin/env bash
# The root heap (depth 0) is never collected (issue 115): a sequential program, or the part of a program that runs
# before the scheduler boots, keeps all it allocates. Three designs on the fork, each a fork PR on upstream main
# 5677a3830: A (fork PR 23, collect the root heap before the scheduler boots), E (fork PR 34, one heap before the
# boot, handed to the running thread) and option 1 (fork PR 35, callbacks in their caller's heap). Each program
# is run on main and on the three designs; right: MLton's output (boot: main's, which needs the scheduler).
#   loop, live         sequential, no fork-join: garbage in a loop; live data kept at depth 0 across collections
#   export, xheapa,    calls from C (an exported function) before the boot, storing across the depth-0 heaps
#   xheapb
#   boot               depth-0 data from before the boot read after it, at the top level and in parallel
# Usage: ./run.sh    Settings: DESIGNS ("main a e o1"), RUNS (1 per row), P4 (4; 3 under 4 cores), the memory cap
# EV_MEM_MB (2500 here: main keeps everything, and is stopped there), MPL_MAIN, MPL_D0_A, MPL_D0_E, MPL_D0_O1
# (existing compilers), and those of common/lib.sh.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
DESIGNS=${DESIGNS:-main a e o1}
RUNS=${RUNS:-1}
if [ -z "${P4:-}" ]; then if [ "$(ev_cores)" -ge 4 ]; then P4=4; else P4=3; fi; fi
EV_MEM_MB=${D0_MEM_MB:-2500}
EV_TLIMIT=${D0_TLIMIT:-300}
SMALL_MB=300    # every design stays under this in every case; main goes far above (it keeps all it allocates)
CASES="loop live export xheapa xheapb boot"

ev_init depth0-root-heap "The root heap at depth 0 (issue 115): upstream main against designs A, E and option 1"
W=$EV_O/src; mkdir -p "$W"; cp "$HERE"/*.sml "$HERE"/*.mlb "$HERE"/*.c "$W"/
name() { case $1 in main) echo main ;; a) echo d0-a ;; e) echo d0-e ;; o1) echo d0-o1 ;; esac; }
label() { case $1 in main) echo "main" ;; a) echo "A (PR 23)" ;; e) echo "E (PR 34)" ;; o1) echo "option 1 (PR 35)" ;; esac; }
for d in $DESIGNS; do
  [ -n "$(name "$d")" ] || { ev_say "unknown design $d (main a e o1)"; exit 2; }
  m=$(ev_mpl "$(name "$d")") || exit 1
  for c in $CASES; do
    case $c in
      export|xheapa|xheapb)   # an exported function, called from export.c, which includes export.h from its own
                              # folder: so the header is made in a copy of the sources, then the program
        ( cd "$W" && "$m" -export-header export.h -stop tc "$c.mlb" \
            && "$m" -output "$EV_O/bin/$c.$d" "$c.mlb" export.c "$EV_ROOT/common/segvbt.c" ) \
          > "$EV_O/bin/$c.$d.compile.log" 2>&1 || { ev_say "compile failed: $c.$d (bin/$c.$d.compile.log)"; tail -20 "$EV_O/bin/$c.$d.compile.log" >&2; exit 1; } ;;
      *) ev_compile "$m" "$c.$d" "$HERE/$c.mlb" || exit 1 ;;
    esac
  done
done

# expect_peak CASE: the peaks seen before (Linux x86-64 2026-11-26, verify-115-prs.sh; macOS arm64 2026-11-28)
expect_peak() {
  case $1 in
    loop) echo "Linux: main 3596, the designs 3; macOS: main past the cap, the designs 4" ;;
    live) echo "Linux: main stopped at 4 GB, the designs 236; macOS: main 4838, the designs 236" ;;
    export) echo "Linux: main stopped at 4 GB, the designs 3-4; macOS: main past the cap, the designs 4-6" ;;
    xheapa) echo "Linux: main 2179, the designs 26; macOS: main 1939, the designs 29" ;;
    xheapb) echo "Linux: main 2234, the designs 21-26; macOS: main 1985, the designs 27-29" ;;
    boot) echo "Linux: main 1634-1639, the designs 109-115; macOS: main 1451-1455, the designs 111-115" ;;
  esac
}
# maxpeak ROW: the largest peak (MB) of ROW's runs; "killed" when one was stopped over the cap
maxpeak() { awk -F'\t' -v r="$1" '$1 == r { if ($4 ~ /killed over/) k = 1; if ($5 + 0 > m) m = $5 + 0 } END { if (k) printf "over %d (stopped)", m; else print m + 0 }' "$EV_O/runs.tsv"; }
for c in $CASES; do
  case $c in boot) procs="1 $P4"; ok="^$(tail -1 "$HERE/boot.ok")\$" ;; *) procs=1; ok="^$(tail -1 "$HERE/$c.ok")\$" ;; esac
  for p in $procs; do
    for i in $(seq 1 "$RUNS"); do
      for d in $DESIGNS; do ev_run "$c, procs $p, $(label "$d")" "$ok" "$EV_O/bin/$c.$d" @mpl procs "$p" --; done
    done
    peaks=""; small=yes; big=-
    for d in $DESIGNS; do
      r="$c, procs $p, $(label "$d")"
      if [ "$d" = main ]; then ev_row "$r" "keeps all it allocates: far above the designs, or stopped at the cap"
      else ev_row "$r" "right, as $( [ "$c" = boot ] && echo "main" || echo "MLton")"; fi
      pk=$(maxpeak "$r"); peaks="$peaks${peaks:+, }$(label "$d") $pk"
      if [ "$d" = main ]; then case $pk in over*) big=yes ;; *) big=no; [ "$pk" -gt 1000 ] && big=yes ;; esac
      else [ "$pk" -le "$SMALL_MB" ] 2>/dev/null || small=no; fi
    done
    ev_row_text "$c, procs $p, peak memory (MB)" "$peaks; the designs under $SMALL_MB MB: $small; main above 1000 MB: $big" "$(expect_peak "$c")"
  done
done
ev_note "Each case is compiled with each build and run at procs 1 (boot also at procs $P4), $RUNS run(s) per row, under a cap of $EV_MEM_MB MB. Right: the output's last line is the reference's (\`CASE.ok\`: MLton 20241230's output; \`boot.ok\`: upstream main's, since boot needs the scheduler). The export cases are linked with export.c."
ev_finish
