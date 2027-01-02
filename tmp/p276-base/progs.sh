#!/usr/bin/env bash
# TEMPORARY (branch tmp-276, not for merging). progs.sh FOLDER run|time: PR 276's new version against upstream main cb1dd50de.
#   run   issue 269's program, the same race with vector payloads, and weak objects read across an entanglement
#   time  pin.sml (ns per entangled read) and two parallel-ml-bench programs, builds alternating. A shared GitHub machine: medians
set -u
HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
. "$HERE/../../common/lib.sh"
NAME=$1; MODE=$2; EV_KEEP=all; BAD=0; BS="up-cb1d p276"; EV_TLIMIT=120
CC=(-cc-opt -Wno-error=incompatible-pointer-types); I64=(-default-type int64 -default-type word64)
case $MODE in run|time) ;; *) ev_say "unknown mode $MODE"; exit 2 ;; esac
ev_init "$NAME" "PR 276 on PO_workList against upstream main cb1dd50de: $MODE"
comp() { local m b=$1 o=$2 f=$3; shift 3; m=$(ev_mpl "$b") || exit 1; ev_compile "$m" "$o" "$f" "${CC[@]}" "$@" || exit 1; }
med() { sort -n | awk '{ a[NR] = $1 } END { if (NR) print a[int((NR + 1) / 2)] }'; }
lim() { perl -e 'alarm shift; exec @ARGV' "$@"; }   # macOS has no timeout command
if [ "$MODE" = run ]; then
  for b in $BS; do
    comp "$b" "t269.$b" "$HERE/t269.mlb"; comp "$b" "t269d.$b" "$HERE/t269.mlb" -debug true; comp "$b" "t269s.$b" "$HERE/t269s.mlb"
    comp "$b" "wk.$b" "$HERE/wk.mlb" "${I64[@]}"; comp "$b" "wkd.$b" "$HERE/wk.mlb" "${I64[@]}" -debug true
  done
  for i in 1 2 3 4 5; do for n in 20000 100000 500000; do for b in $BS; do ev_run "t269 n $n, procs 4: $b" '^[0-9]+ [0-9]+$' "$EV_O/bin/t269.$b" @mpl procs 4 -- $n; done; done; done
  for i in 1 2 3; do for b in $BS; do ev_run "t269 n 20000, debug runtime, procs 4: $b" '^[0-9]+ [0-9]+$' "$EV_O/bin/t269d.$b" @mpl procs 4 -- 20000; done; done
  for i in 1 2 3 4 5; do for m in vlist vtup2 vvec1 vref; do for b in $BS; do ev_run "t269s $m, procs 4: $b" ' bad 0 .* ok$' "$EV_O/bin/t269s.$b" @mpl procs 4 -- $m 20000 16; done; done; done
  for i in 1 2 3; do for p in 2 4; do for b in $BS; do
    ev_run "weak objects, procs $p: $b" ' bad 0 entangled yes$' "$EV_O/bin/wk.$b" @mpl procs $p -- 20 50
    ev_run "weak objects, debug runtime, procs $p: $b" ' bad 0 entangled yes$' "$EV_O/bin/wkd.$b" @mpl procs $p -- 20 50; done; done; done
  for l in "t269 n 20000, procs 4" "t269 n 100000, procs 4" "t269 n 500000, procs 4" "t269 n 20000, debug runtime, procs 4" "t269s vlist, procs 4" "t269s vtup2, procs 4" "t269s vvec1, procs 4" "t269s vref, procs 4" \
      "weak objects, procs 2" "weak objects, procs 4" "weak objects, debug runtime, procs 2" "weak objects, debug runtime, procs 4"; do for b in $BS; do ev_row "$l: $b" "-"; done; done
else
  for b in $BS; do comp "$b" "pin.$b" "$HERE/pin.mlb" "${I64[@]}"; done
  for i in $(seq 1 9); do for b in $BS; do lim 120 "$EV_O/bin/pin.$b" @mpl procs 2 -- 20000 9 100 > "$EV_O/runs/pin.$b.$i.txt" 2>&1 || { ev_say "pin $b run $i: exit $?"; BAD=1; }; done; done
  for k in single mut list again; do for b in $BS; do
    ev_row_text "pin, $k: $b" "$(for i in $(seq 1 9); do sed -n "s/^$k ns \(.*\) sum.*/\1/p" "$EV_O/runs/pin.$b.$i.txt" | tr ' ' '\n' | grep . | med; done | med) ns an object (median of 9 runs)" "-"
    ev_row_text "entanglements in one run, $k: $b" "$(sed -n "s/^$k ns .* entangled //p" "$EV_O/runs/pin.$b.1.txt")" "-"; done; done
  # short lists: one read pins K objects, so a cost per call shows most at K 1
  for i in $(seq 1 9); do for k in 1 2 10; do for b in $BS; do lim 120 "$EV_O/bin/pin.$b" @mpl procs 2 -- 20000 9 $k > "$EV_O/runs/pinK$k.$b.$i.txt" 2>&1 || { ev_say "pin K $k $b run $i: exit $?"; BAD=1; }; done; done; done
  for k in 1 2 10; do for b in $BS; do
    ev_row_text "pin, lists of $k: $b" "$(for i in $(seq 1 9); do sed -n "s/^list ns \(.*\) sum.*/\1/p" "$EV_O/runs/pinK$k.$b.$i.txt" | tr ' ' '\n' | grep . | med; done | med) ns an object (median of 9 runs)" "-"; done; done
  # parallel-ml-bench, with its library from the commit its sml.pkg pins (as findings/rb-fastpath does)
  S=$EV_O/src; mkdir -p "$S"
  fetch() { mkdir -p "$3" && git -C "$3" init -q && git -C "$3" fetch -q --depth 1 "$1" "$2" && git -C "$3" checkout -q FETCH_HEAD; }
  PML=342bfd3bc66719cc777931ac99b66a2d31cd2492; LIB=6cfabda8fd78ffc8d9739abc456a7009bebb50a9
  fetch https://github.com/MPLLang/parallel-ml-bench "$PML" "$S/pml" && fetch https://github.com/MPLLang/mpllib "$LIB" "$S/lib" || { ev_say "could not fetch the benchmarks"; exit 1; }
  mkdir -p "$S/pml/mpl/lib/github.com/mpllang"; cp -R "$S/lib/lib/github.com/mpllang/mpllib" "$S/pml/mpl/lib/github.com/mpllang/mpllib"
  # MPL.GC.internalBytesReclaimed is gone from MPL's basis (as findings/rb-fastpath does)
  sed -i.orig 's/(LargeInt.toString o MPL.GC.internalBytesReclaimed)/(fn () => "n\/a")/' "$S/pml/mpl/lib/github.com/mpllang/mpllib/compat/mpl.sml"
  for b in $BS; do for p in bfs-tree-entangled dedup-entangled; do comp "$b" "$p.$b" "$S/pml/mpl/bench/$p/$p.mlb" -mlb-path-var "COMPAT mpl" "${I64[@]}"; done; done
  # a random graph: 1,000,000 vertices of out-degree 10, always the same one
  python3 -c '
import random, sys
random.seed(276); n = 1000000; d = 10
with open(sys.argv[1], "w") as f:
    f.write("AdjacencyGraph\n%d\n%d\n" % (n, n * d))
    f.write("\n".join(str(i * d) for i in range(n)) + "\n")
    for i in range(n): f.write("\n".join(str(int(random.random() * n)) for _ in range(d)) + "\n")
' "$EV_O/g.adj" || { ev_say "could not make the graph"; exit 1; }
  for i in $(seq 1 11); do for b in $BS; do
    lim 200 "$EV_O/bin/bfs-tree-entangled.$b" @mpl procs 4 -- "$EV_O/g.adj" -repeat 20 > "$EV_O/runs/bfs.$b.$i.txt" 2>&1 || { ev_say "bfs $b run $i: exit $?"; BAD=1; }
    lim 200 "$EV_O/bin/dedup-entangled.$b" @mpl procs 4 -- -N 2000000 -repeat 20 > "$EV_O/runs/dedup.$b.$i.txt" 2>&1 || { ev_say "dedup $b run $i: exit $?"; BAD=1; }; done; done
  for p in bfs dedup; do for b in $BS; do
    ev_row_text "$p, procs 4: $b" "$(for i in $(seq 1 11); do sed -n 's/^average *\([0-9.]*\).*/\1/p' "$EV_O/runs/$p.$b.$i.txt"; done | med) s (median of 11 runs of 20)" "-"; done; done
fi
ev_finish
exit $BAD
