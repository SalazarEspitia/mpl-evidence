#!/usr/bin/env bash
# TEMPORARY (branch tmp-ccd, not for merging): a concurrent collection (CC) that drops a remembered entry it needs, on upstream main
# 45d66a4e0 (main) and on it with two candidate fixes: depth (the filter compares with the heap's depth at registration) and one (depth, and
# one collection per chain by default); and fork PR 84 (p84), the debug runtime's heartbeat walks. The folder's name chooses what runs:
#   ccd-loss            onecc (one collection, plain ML) at procs 2 and 4, its control, lost (two overlapping collections, plain ML), and e, b2, f0 and f5
#                       (the same with a helper that sees the heaps: a round is kept, lost, or missed when the case didn't arise), release runtime;
#                       then a2 (one collection) with the debug runtime, all three builds with PR 84, without which such runs can stall
#   ccd-lostctl         lost and its control (the array stays reachable from the second collection's heap), main only, in turn; the failed runs' output
#   ccd-heartbeat       100 MB live in the debug runtime at the default heartbeat, main against p84
#   ccd-suite-X         MPL's examples (release and debug) and MLton's regression suite, main against X (p84, depth, one)
#   ccd-suitedbg-X      the regression suite on the debug runtime, main against X
# Settings: RUNS (20: the onecc rows; half of it for lost, a tenth for the others), and common/lib.sh's, examples.sh's (EX_*) and regsuite.sh's (REG_*).
set -u
SRC=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/src
. "$SRC/../../../common/lib.sh"
NAME=${CCD_FOLDER:-ccd-loss}; N=${RUNS:-20}; X=${NAME##*-}
build_of() { case $1 in main) echo up-45d6 ;; *) echo "ccd-$1" ;; esac; }
ev_init "$NAME" "A concurrent collection that frees reachable objects: $NAME"
# comp OUT BUILD MLB [FLAG...] [-- FILE.c...]
comp() {
  local out=$1 m mlb=$3 fl="" c=0 a cs=""; m=$(ev_mpl "$(build_of "$2")") || return 1; shift 3
  for a in "$@"; do if [ "$a" = -- ]; then c=1; elif [ $c = 1 ]; then cs="$cs $a"; else fl="$fl $a"; fi; done
  # shellcheck disable=SC2086
  ( cd "$SRC" && "$m" $fl -output "$EV_O/bin/$out" "$mlb" $cs "$EV_ROOT/common/segvbt.c" ) > "$EV_O/bin/$out.compile.log" 2>&1 \
    || { ev_say "compile failed: $out"; tail -20 "$EV_O/bin/$out.compile.log" >&2; BAD=1; return 1; }
}
BAD=0
# rows LABEL BUILDS N OK PROG EXPECTED -- ARGS: the builds in turn. EXPECTED: "BUILD=text|BUILD=text"
rows() {
  local lab=$1 bs=$2 n=$3 ok=$4 prog=$5 ex=$6 i b e; shift 7
  for i in $(seq 1 "$n"); do for b in $bs; do ev_run "$lab, $b" "$ok" "$EV_O/bin/$prog.$b" "$@"; done; done
  for b in $bs; do e=$(echo "$ex" | tr '|' '\n' | sed -n "s/^$b=//p"); ev_row "$lab, $b" "${e:--}"; done
}
# rounds LABEL BUILDS: the rounds kept, lost and missed, over the runs that printed their counts
rounds() {
  local b t
  for b in $2; do
    t=$(cat "$EV_O/runs/$(echo "$1, $b" | tr -c 'A-Za-z0-9._\n-' '_')".*.txt | grep -a -E 'rounds [0-9]+ .* lost [0-9]+' | awk '
      { for (i = 1; i < NF; i++) { if ($i == "kept") k += $(i+1); else if ($i == "lost") l += $(i+1); else if ($i ~ /^missed/) m += $(i+1); else if ($i == "aborted") a += $(i+1) } n++ }
      END { printf "kept %d, lost %d, missed %d, given up %d, in %d runs", k, l, m, a, n }')
    ev_row_text "$1, $b: rounds" "$t" "-"
  done
}
case $NAME in
ccd-loss)
  B="main depth one"; CC="max-cc-depth 1 min-cc-size 1M cc-par-threshold-ratio 1.5 cc-seq-threshold-ratio 1.5"; T=$(( (N + 9) / 10 )); EV_TLIMIT=60
  all() { local p=$1 b; shift; for b in $B; do comp "$p.$b" "$b" "$@" || return 1; done; }
  FIX="main=fails|depth=right in every run|one=right in every run"; ONLY1="main=loses data|depth=loses data|one=loses nothing (the second collection never starts)"
  if all onecc onecc.mlb; then for p in 2 4; do rows "onecc, procs $p" "$B" "$N" '^right$' onecc "$FIX" -- @mpl procs $p --; done; fi
  comp oneccctl.main main oneccctl.mlb && rows "onecc control, procs 4" main "$N" '^right$' oneccctl "main=right in every run" -- @mpl procs 4 --
  all lost lost.mlb && rows "lost, procs 4" "$B" $(( (N + 1) / 2 )) '^right' lost "main=fails|depth=fails|one=right in every run" -- @mpl procs 4 --
  # shellcheck disable=SC2086
  all e e.mlb -- addr-e.c && { rows "e, procs 4" "$B" $T ' lost 0 ' e "$ONLY1" -- @mpl procs 4 $CC -- 50 0 3000000 8192 0; rounds "e, procs 4" "$B"; }
  all b2 b2.mlb -- addr-b2.c && { rows "b2, procs 4" "$B" $T ' lost 0 ' b2 "$ONLY1" -- @mpl procs 4 -- 50 0 0 1; rounds "b2, procs 4" "$B"; }
  # shellcheck disable=SC2086
  all f f.mlb -- addr-e.c && for m in 0 5; do rows "f$m, procs 4" "$B" $T ' lost 0 ' f "$ONLY1" -- @mpl procs 4 $CC -- 50 $m 3000000 8192 0; rounds "f$m, procs 4" "$B"; done
  BD="p84 depthdbg onedbg"; EV_TLIMIT=100; ok=1; for b in $BD; do comp "a2.$b" "$b" a2.mlb -debug true -- addr-b2.c || ok=0; done
  [ $ok = 1 ] && { rows "a2, debug runtime, procs 4" "$BD" $(( (N + 1) / 2 )) ' lost 0 ' a2 "p84=loses data or crashes|depthdbg=loses nothing|onedbg=loses nothing" -- @mpl procs 4 -- 5 2 1 1000000; rounds "a2, debug runtime, procs 4" "$BD"; }
  ;;
ccd-lostctl)
  EV_TLIMIT=60; EV_KEEP=failed
  if comp lost.main main lost.mlb && comp lostctl.main main lostctl.mlb; then
    for i in $(seq 1 "$N"); do for v in "lost:lost, procs 4" "lostctl:lost control, procs 4"; do
      ev_run "${v#*:}" '^right' "$EV_O/bin/${v%%:*}.main" @mpl procs 4 --; done; done
    ev_row "lost, procs 4" "fails in some runs"; ev_row "lost control, procs 4" "right in every run"
    for f in "$EV_O"/runs/lost*.txt; do [ -s "$f" ] && ev_say "$(basename "$f" .txt): $(grep -a -v '^segv-bt' "$f" | tail -2 | tr '\n' ' ' | cut -c1-200)"; done
  fi ;;
ccd-heartbeat)
  EV_TLIMIT=90; for b in main p84; do comp "bigheap.$b" "$b" bigheap.mlb -debug-runtime true || true; done
  [ $BAD = 0 ] && rows "100 MB live, debug runtime" "main p84" 3 '^bigheap .* len ok' bigheap "main=hung on 4 KiB chunks|p84=right in every run" -- @mpl procs 4 -- 100 40 ;;
ccd-suite-*|ccd-suitedbg-*)
  pair() { # pair LABEL TOOL TAG: main against X with common/TOOL.sh
    local lab=$1 tool=$2 tag=$3 s c rc r
    for s in main "$X"; do r=$(ev_mpl "$(build_of "$s")") || { BAD=1; return; }
      "$EV_ROOT/common/$tool.sh" run "$r" "$EV_O/$tag/$s" > "$EV_O/runs/$tag-$s.log" 2>&1
      [ -s "$EV_O/$tag/$s/results.txt" ] && cp "$EV_O/$tag/$s/results.txt" "$EV_O/runs/$tag-$s.results.txt" || BAD=1; done
    c=$("$EV_ROOT/common/$tool.sh" compare "$EV_O/$tag/main" "$EV_O/$tag/$X" 2>&1); rc=$?
    case $rc in 0) r="identical" ;; 3) r="different: $(echo "$c" | sed 1d | tr '\n' ';' | cut -c1-600)" ;; *) r="the comparison failed (exit $rc)"; BAD=1 ;; esac
    ev_row_text "$lab, main against $X" "$r; $X: $(grep -c PASS "$EV_O/runs/$tag-$X.results.txt") lines with PASS, main: $(grep -c PASS "$EV_O/runs/$tag-main.results.txt")" "identical"
  }
  case $NAME in
    ccd-suite-*) EX_FLAVOURS="rel dbg" pair "examples" examples examples; REG_FLAGS="" pair "regression suite" regsuite suite ;;
    *) REG_FLAGS="-debug-runtime true" pair "regression suite, debug runtime" regsuite suitedbg ;;
  esac ;;
*) echo "run.sh: unknown folder $NAME" >&2; exit 2 ;;
esac
ev_note "Builds (TEMPORARY, branch tmp-ccd): all on upstream main 45d66a4e0; see the head of tmp/ccd-loss/run.sh and common/refs.sh."
ev_finish
exit $BAD
