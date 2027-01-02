#!/usr/bin/env bash
# TEMPORARY (branch tmp-alts, not for merging). alt.sh FOLDER MODE: approaches the fork PRs' texts reject, built and run beside main and the PR.
#   race     issue 287's program (findings/src-acq) at procs 2, 4, 8: main, PR 52 and its alternatives; RUNS each. Compiled with
#            -fno-tree-sink, so that no read skips the barrier (fork PR 58's bug, not this one)
#   racedbg  the same on the debug runtime, procs 2
#   wit      the read barrier's fast path (findings/rb-fastpath, rbrepro): rounds that skip the barrier. "nts": with -fno-tree-sink
#   stores   ns per barriered store (wrloop.sml), builds alternating: medians. A shared GitHub machine, not a quiet one
#   num      ns per Int.toString, Word.toString, Real.toString (num.sml), builds alternating: medians
#   deps     findings/retire-dependants' program, PR 18's alternative
#   root     findings/root-entry-rfixed's programs, PR 56 and its alternative
set -u
HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
. "$HERE/../../common/lib.sh"
NAME=$1; MODE=$2; F=$EV_ROOT/findings; EV_KEEP=all
CC=(-cc-opt -Wno-error=incompatible-pointer-types)
ev_init "$NAME" "Approaches the fork PRs reject, built: $MODE"
comp() { # comp BUILD OUT MLB FLAG...
  local m b=$1 o=$2 f=$3; shift 3
  m=$(ev_mpl "$b") || exit 1
  ev_compile "$m" "$o" "$f" "${CC[@]}" "$@" || exit 1
}
med() { sort -n | awk '{ a[NR] = $1 } END { if (NR) print a[int((NR + 1) / 2)] }'; }
timed() { # timed PROGRAM BUILDS MODES ARG...: REPS rounds, builds in turn
  local p=$1 bs=$2 ms=$3 b i k; shift 3
  for i in $(seq 1 "${REPS:-7}"); do for b in $bs; do
    perl -e 'alarm shift; exec @ARGV' 300 "$EV_O/bin/$p.$b" @mpl procs 1 -- "$@" > "$EV_O/runs/$p.$b.$i.txt" 2>&1 || { ev_say "  $p $b run $i: exit $?: $(tail -1 "$EV_O/runs/$p.$b.$i.txt")"; BAD=1; }
  done; done
  for k in $ms; do
    for b in $bs; do
      ev_row_text "$p $k: $b" "$(for i in $(seq 1 "${REPS:-7}"); do sed -n "s/^$k ns \(.*\) sum.*/\1/p" "$EV_O/runs/$p.$b.$i.txt" | tr ' ' '\n' | grep . | med; done | med) ns (median of ${REPS:-7} runs)" "-"
    done
  done
}
case $MODE in
  race|racedbg)
    BS="up-41db p52-1603 a52r a52v a52b a52d"; OK='^srcacq .* ok$'
    if [ "$MODE" = race ]; then
      EV_TLIMIT=90
      for b in $BS; do comp "$b" "srcacq.$b" "$F/src-acq/srcacq.mlb" -cc-opt -fno-tree-sink; done
      for i in $(seq 1 "${RUNS:-10}"); do for p in 2 4 8; do for b in $BS; do
        ev_run "release, procs $p: $b" "$OK" "$EV_O/bin/srcacq.$b" @mpl procs $p -- arr 10 5000 700 1000 1 8 0 0; done; done; done
      for p in 2 4 8; do for b in $BS; do ev_row "release, procs $p: $b" "-"; done; done
    else
      EV_TLIMIT=200
      for b in $BS; do comp "$b" "srcacq.$b" "$F/src-acq/srcacq.mlb" -debug true -cc-opt -fno-tree-sink; done
      for i in $(seq 1 "${RUNS:-5}"); do for b in $BS; do
        ev_run "debug runtime, procs 2: $b" "$OK" "$EV_O/bin/srcacq.$b" @mpl procs 2 -- arr 5 2000 700 1000 1 8 0 0; done; done
      for b in $BS; do ev_row "debug runtime, procs 2: $b" "-"; done
    fi ;;
  wit)
    BS="up-41db rbf-1ee3 a58m p59 a59p a59f"
    for b in $BS; do comp "$b" "rb.$b" "$F/rb-fastpath/rbrepro.mlb"; done
    for b in up-41db a58m; do comp "$b" "rb.$b.nts" "$F/rb-fastpath/rbrepro.mlb" -cc-opt -fno-tree-sink; done
    BS="$BS up-41db.nts a58m.nts"; EV_TLIMIT=200
    for i in $(seq 1 "${RUNS:-8}"); do for p in 2 4; do for b in $BS; do
      ev_run "no round skips the barrier, procs $p: $b" ' skips 0 ' "$EV_O/bin/rb.$b" @mpl procs $p -- wit 200 5000; done; done; done
    for p in 2 4; do for b in $BS; do
      ev_row "no round skips the barrier, procs $p: $b" "-"
      ev_row_text "skips, procs $p: $b" "$(cat "$EV_O"/runs/no_round_skips_the_barrier__procs_${p}__"$(echo "$b" | tr -c 'A-Za-z0-9._\n-' '_')".*.txt 2>/dev/null | sed -n 's/.*rounds \([0-9]*\) skips \([0-9]*\) .*/\2/p' | tr '\n' ' ')" "-"
    done; done ;;
  stores)
    BS="up-41db rbf-1ee3 a58m p59 a59p a59f p69 a69"
    for b in $BS; do comp "$b" "wrloop.$b" "$HERE/wrloop.mlb" -default-type int64 -default-type word64; done
    timed wrloop "$BS" "int nil same dense up rw sort down" 1 10000000 3 200000 ;;
  num)
    BS="up-41db p67 a67"
    for b in $BS; do comp "$b" "num.$b" "$HERE/num.mlb"; done
    timed num "$BS" "int word real" 5000000 ;;
  deps)
    EV_TLIMIT=200
    for b in up-41db a18; do
      comp "$b" "deps.$b" "$F/retire-dependants/deps.mlb" -default-type int64 -default-type word64
      comp "$b" "deps.$b.dbg" "$F/retire-dependants/deps.mlb" -default-type int64 -default-type word64 -debug-runtime true
      comp "$b" "srcacq.$b" "$F/src-acq/srcacq.mlb"; comp "$b" "rb.$b" "$F/rb-fastpath/rbrepro.mlb"
    done
    sum() { awk -v n="$1" -v r="$2" 'BEGIN { printf "%.0f", r * (8 * n * (n - 1) / 2 + 28 * n) }'; }
    for i in $(seq 1 "${RUNS:-10}"); do for b in up-41db a18; do
      ev_run "deps, release: $b" "^deps N=200000 R=16 sum $(sum 200000 16)\$" "$EV_O/bin/deps.$b" @mpl procs 4 -- 200000 16
      ev_run "deps, debug runtime: $b" "^deps N=50000 R=2 sum $(sum 50000 2)\$" "$EV_O/bin/deps.$b.dbg" @mpl procs 4 -- 50000 2
      ev_run "rbrepro (an entangled reader): $b" ' skips [0-9]* ' "$EV_O/bin/rb.$b" @mpl procs 4 -- wit 200 5000
    done; done
    for b in up-41db a18; do for r in "deps, release" "deps, debug runtime" "rbrepro (an entangled reader)"; do ev_row "$r: $b" "-"; done; done ;;
  root)
    EV_TLIMIT=120
    for b in up-41db r56-b9ba a56; do for p in rootentry rootimm; do comp "$b" "$p.$b.dbg" "$F/root-entry-rfixed/$p.mlb" -debug true; comp "$b" "$p.$b" "$F/root-entry-rfixed/$p.mlb"; done
      comp "$b" "stalesrc.$b.dbg" "$F/root-entry-rfixed/stalesrc.mlb" -debug true; done
    for i in $(seq 1 "${RUNS:-4}"); do for b in up-41db r56-b9ba a56; do for p in rootentry rootimm; do
      ev_run "$p, debug runtime: $b" "^$p rounds .* damaged 0 invalid 0 " "$EV_O/bin/$p.$b.dbg" @mpl procs 4 -- 100 1
      ev_run "$p, release: $b" "^$p rounds .* damaged 0 invalid 0 " "$EV_O/bin/$p.$b" @mpl procs 4 -- 100 1; done; done; done
    EV_TLIMIT=40
    for i in $(seq 1 "${SRUNS:-40}"); do for b in up-41db r56-b9ba a56; do ev_run "stalesrc, debug runtime: $b" '^end$' "$EV_O/bin/stalesrc.$b.dbg" @mpl procs 4 -- write; done; done
    for b in up-41db r56-b9ba a56; do for p in rootentry rootimm; do ev_row "$p, debug runtime: $b" "-"; ev_row "$p, release: $b" "-"; done; ev_row "stalesrc, debug runtime: $b" "-"; done ;;
  acd) # issue 310's program, and the examples' total time and peak memory, builds one after the other (a shared GitHub machine)
    BS="up-41db a310s a310k a310n a310e"; EV_TLIMIT=120
    for b in $BS; do comp "$b" "top.$b" "$F/ancestor-chunk-depth0/top-ref-gc.mlb" -default-type int64; done
    for i in $(seq 1 "${RUNS:-3}"); do for p in 1 4; do for b in $BS; do
      ev_run "min-collection-depth 1, procs $p: $b" '^5050$' "$EV_O/bin/top.$b" @mpl procs $p min-collection-depth 1 -- 100000; done; done; done
    for p in 1 4; do for b in $BS; do r="min-collection-depth 1, procs $p: $b"; ev_row "$r" "-"
      ev_row_text "peak MB, procs $p: $b" "$(awk -F'\t' -v r="$r" '$1 == r { print $5 }' "$EV_O/runs.tsv" | sort -n | tr '\n' ' ')" "-"; done; done
    for i in 1 2 3; do for b in $BS; do EX_FLAVOURS=rel "$EV_ROOT/common/examples.sh" run "$b" "$EV_O/ex-$b.$i" > "$EV_O/runs/ex-$b.$i.log" 2>&1; done; done
    for b in $BS; do for p in 1 4; do
      ev_row_text "13 examples, procs $p: $b" "$(for i in 1 2 3; do awk -F'\t' -v p=$p 'NR > 1 && $2 == p { n += ($4 == "PASS"); t += $6; m += $7 } END { printf "%d pass, %.1f s, peaks add up to %d MB; ", n, t / 1000, m }' "$EV_O/ex-$b.$i/results.tsv"; done)" "13 pass"; done; done ;;
  addr) # the native code generator on arm64: plain loads (main), ldar (PR 58), an address dependency
    BS="up-41db rbf-1ee3 a58d"; EV_TLIMIT=200
    for b in $BS; do
      comp "$b" "rb.$b" "$F/rb-fastpath/rbrepro.mlb" -codegen vibe-arm64; comp "$b" "rdloop.$b" "$HERE/rdloop.mlb" -codegen vibe-arm64 -default-type int64 -default-type word64
      d=$EV_O/runs/asm-$b; mkdir -p "$d"; cp "$F/rb-fastpath/rbmp.sml" "$F/rb-fastpath/rbmp.mlb" "$d/"
      (cd "$d" && "$(ev_mpl "$b")" -codegen vibe-arm64 -detect-entanglement true "${CC[@]}" -keep g -output rbmp rbmp.mlb) > "$d/compile.log" 2>&1
      ev_row_text "rbmp's code: $b" "ldar $(cat "$d"/rbmp.*.s | grep -c '^[[:space:]]*ldar[[:space:]]'), eor of a register with itself $(cat "$d"/rbmp.*.s | grep -c -E '^[[:space:]]*eor[[:space:]]+x7, *(x[0-9]+), *\1[[:space:]]*$')" "-"
    done
    for i in $(seq 1 "${RUNS:-8}"); do for p in 2 3; do for b in $BS; do
      ev_run "no round skips the barrier, procs $p: $b" ' skips 0 ' "$EV_O/bin/rb.$b" @mpl procs $p -- wit 200 5000; done; done; done
    for p in 2 3; do for b in $BS; do ev_row "no round skips the barrier, procs $p: $b" "-"
      ev_row_text "skips, procs $p: $b" "$(cat "$EV_O"/runs/no_round_skips_the_barrier__procs_${p}__"$b".*.txt 2>/dev/null | sed -n 's/.*rounds \([0-9]*\) skips \([0-9]*\) .*/\2/p' | tr '\n' ' ')" "-"; done; done
    timed rdloop "$BS" "near far" 50000000 3 ;;
  hello) # PR 10's text: the two programs of its description, on main and on the PR's head
    for b in up-41db pr10; do m=$(ev_mpl "$b") || exit 1
      for x in hello cas-con; do for k in off s1 s2 both; do
        case $k in off) fl= ;; s1) fl="-enable-pass splitTypes1" ;; s2) fl="-enable-pass splitTypes2" ;; both) fl="-enable-pass splitTypes1 -enable-pass splitTypes2" ;; esac
        o=$EV_O/bin/$x.$b.$k
        # shellcheck disable=SC2086
        if (cd "$HERE" && "$m" $fl -output "$o" $x.mlb) > "$EV_O/runs/$x.$b.$k.log" 2>&1; then r="prints $("$o" 2>&1 | head -2 | tr '\n' ' ')"
        else r="compile fails: $(grep -a -o -E 'Fail: .*|[A-Za-z_0-9]+ has no .*|TypeError.*|bug found in.*' "$EV_O/runs/$x.$b.$k.log" | head -1 | cut -c1-120)"; fi
        ev_row_text "$x, $k: $b" "$r" "-"; done; done; done ;;
  ctl) # findings/src-acq's control (r in the parent's heap), which crashed on main 330541cb9 on GitHub's Mac: older mains, and PRs 58 and 52
    BS="old41 old45 old78 up-41db rbf-1ee3 p52-1603"; EV_TLIMIT=200
    for b in $BS; do comp "$b" "srcacq.$b" "$F/src-acq/srcacq.mlb"; done
    for i in $(seq 1 "${RUNS:-6}"); do for b in $BS; do
      ev_run "control, procs 4: $b" '^srcacq .* ok$' "$EV_O/bin/srcacq.$b" @mpl procs 4 -- arr 10 5000 700 1000 1 8 0 1; done; done
    for b in $BS; do ev_row "control, procs 4: $b" "-"; done ;;
  *) echo "unknown mode: $MODE" >&2; exit 2 ;;
esac
ev_finish
exit "${BAD:-0}"
