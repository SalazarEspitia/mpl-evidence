#!/usr/bin/env bash
# TEMPORARY (branch tmp-rbt, not for merging). The folder's name chooses what runs:
#   rbt-code       main 41dbc1ad9 (main), fork PR 58 (acq), PR 59 on it (rel) and PR 59's release store as a compiler primitive (prim), with this
#                  machine's C compiler, clang (when installed) and the native code generator (vibe): the store after each write barrier call,
#                  the order of the read barrier's two loads, and the witness (reads that skip the barrier) at procs 2 and 4
#   rbt-suite      MPL's examples (release and debug) and MLton's regression suite, main against prim
#   rbt-suitevibe  the regression suite with the native code generator, acq against prim
#   sqc-fix        copies of arrays of pointers (array-copy-par, fmtblocks) on main 45d66a4e0 (main), upstream PR 315 (r315) and the copy as an
#                  SML loop in the basis library (loop); the loop also on the debug runtime
#   sqc-dbg        array-copy-par on the debug runtime at procs 1: loop, r315, and loop with fork PR 84 (the debug runtime's heartbeat walks), in turn
#   sqc-suite      as rbt-suite, main 45d66a4e0 against loop
#   pcl-wit        the parallel suspect clear (upstream issue 261): main 45d66a4e0 against pcl-fix (no local collection of the clear set's depth
#                  during the clear), in turn: the witness at procs 4 and 8 (PCL_N runs each, 200; only crashes count here, main's skips don't)
#                  and the parallel-clear program t3 (PCL_T runs per row, 10)
# Exits with 1 when something other than main isn't as expected.
# Settings: RUNS (5: witness runs per row; twice that for sqc-fix's array-copy-par), WIT ("200 5000"), FMT_N (1000000), GENS, and common/lib.sh's,
#   examples.sh's (EX_*) and regsuite.sh's (REG_*).
set -u
TMPF=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
. "$TMPF/../common/lib.sh"
NAME=${RBT_FOLDER:-rbt-code}; N=${RUNS:-5}; BAD=0
case $(uname -m) in x86_64|amd64) VIBE=vibe-amd64; ARCH=x86_64 ;; *) VIBE=vibe-arm64; ARCH=arm64 ;; esac
build_of() { case $NAME-$1 in rbt-*-main) echo up-41db ;; rbt-*-acq) echo rbf-1ee3 ;; rbt-*) echo "rbt-$1" ;; sqc-*-main|pcl-*-main) echo up-45d6 ;; pcl-*) echo pcl-fix ;; *) echo "sqc-$1" ;; esac; }
NOERR=(-cc-opt -Wno-error=incompatible-pointer-types)   # GCC 14 and later (upstream issue 283)
gen() { case $1 in c) F=("${NOERR[@]}") ;; clang) F=(-cc clang "${NOERR[@]}") ;; vibe) F=(-codegen $VIBE) ;; esac; }
ev_init "$NAME" "Temporary: $NAME"
# allright ROW: every run of ROW was right
allright() { awk -F'\t' -v r="$1" '$1 == r { n++; if ($2 != "right") x = 1 } END { exit (x || !n) }' "$EV_O/runs.tsv"; }

rbt_code() {
  local g b p i m d o r e all="main acq rel prim"
  GENS=${GENS:-c vibe$([ "$(uname -s)" = Linux ] && command -v clang >/dev/null 2>&1 && echo " clang")}
  mkdir -p "$EV_O/runs/code"
  for g in $GENS; do gen "$g"; for b in $all; do
    m=$(ev_mpl "$(build_of $b)") || { BAD=1; return; }
    for p in wrloop rbmp; do
      d=$EV_O/code/$p.$b.$g; mkdir -p "$d"; e=(-detect-entanglement true); [ $p = wrloop ] && e=(-default-type int64 -default-type word64)
      EV_LOCKED=0 EV_CWD=$d ev_exec "$d/compile.log" "$m" "${F[@]}" "${e[@]}" -keep o -output $p "$TMPF/rbt-code/src/$p.mlb"
      if [ "$EV_STATUS" != exit ] || [ "$EV_RC" != 0 ]; then ev_row_text "code: $p, $g, $b" "compile failed: $(tail -2 "$d/compile.log" | tr '\n' ' ' | cut -c1-200)" "-"; BAD=1; continue; fi
      for o in "$d/$p".[0-9]*.o; do objdump -d -r --no-show-raw-insn "$o"; done > "$d/dis" 2>/dev/null
      if [ $p = wrloop ]; then
        r=$(python3 "$TMPF/rbt-code/src/storecheck.py" $ARCH "$d/dis")
        case $b in
          prim) x="bad 0$([ $ARCH = arm64 ] && echo ", a release store after every call")"; case $r in "writeBarrier calls 0,"*) BAD=1 ;; *", bad 0") ;; *) BAD=1 ;; esac ;;
          rel) x="only writeBarrierStore calls"; case $r in *"writeBarrierStore calls 0"*) BAD=1 ;; "writeBarrier calls 0,"*) ;; *) BAD=1 ;; esac ;;
          *) x=$([ $ARCH = arm64 ] && echo "no release stores: all bad" || echo "bad 0") ;;
        esac
      else
        r=$(python3 "$TMPF/rbt-code/src/check_fastpath.py" --arch $ARCH "$d/dis" 2>&1 | tail -1)
        if [ $b = main ]; then x="any order"; else x="the field first in every one$([ $ARCH = arm64 ] && echo ", with an acquire load")"
          case $r in *" fastpaths 0"*|*HEADER_FIRST*|*LDP*|*PLAIN_FIELD*) BAD=1 ;; *FIELD_FIRST*) ;; *) BAD=1 ;; esac; fi
      fi
      ev_row_text "code: $p, $g, $b" "$r" "$x"
      gzip -9 -c "$d/dis" > "$EV_O/runs/code/$p.$b.$g.dis.gz"
    done
    ev_compile "$m" "rbrepro.$b.$g" "$TMPF/rbt-code/src/rbrepro.mlb" "${F[@]}" -detect-entanglement true || BAD=1
  done; done
  for g in $GENS; do for p in 2 4; do
    # shellcheck disable=SC2086
    for i in $(seq 1 "$N"); do for b in $all; do [ -x "$EV_O/bin/rbrepro.$b.$g" ] && ev_run "witness: $g, procs $p, $b" ' skips 0 confirmed 0 ' "$EV_O/bin/rbrepro.$b.$g" @mpl procs $p -- wit ${WIT:-200 5000}; done; done
    for b in $all; do o="witness: $g, procs $p, $b"
      if [ $b = main ]; then ev_row "$o" "skips on x86-64 with GCC"; else ev_row "$o" "right in every run"; allright "$o" || BAD=1; fi; done
  done; done
}
pair() { # pair LABEL TOOL TAG A B: build A against B with common/TOOL.sh
  local lab=$1 tool=$2 tag=$3 a=$4 b=$5 s c rc r
  for s in $a $b; do r=$(ev_mpl "$(build_of "$s")") || { BAD=1; return; }
    "$EV_ROOT/common/$tool.sh" run "$r" "$EV_O/$tag/$s" > "$EV_O/runs/$tag-$s.log" 2>&1
    [ -s "$EV_O/$tag/$s/results.txt" ] && cp "$EV_O/$tag/$s/results.txt" "$EV_O/runs/$tag-$s.results.txt" || BAD=1; done
  c=$("$EV_ROOT/common/$tool.sh" compare "$EV_O/$tag/$a" "$EV_O/$tag/$b" 2>&1); rc=$?
  case $rc in 0) r="identical" ;; 3) r="different: $(echo "$c" | sed 1d | tr '\n' ';' | cut -c1-600)"; BAD=1 ;; *) r="the comparison failed (exit $rc)"; BAD=1 ;; esac
  ev_row_text "$lab, $a against $b" "$r; $b: $(grep -c PASS "$EV_O/runs/$tag-$b.results.txt") lines with PASS, $a: $(grep -c PASS "$EV_O/runs/$tag-$a.results.txt")" "identical"
}
sqc_fix() {
  local b p i k m r x q="$TMPF/sqc-fix/src" B="$EV_O/bin" n=${FMT_N:-1000000}
  for b in main r315 loop loop.dbg; do m=$(ev_mpl "$(build_of ${b%.dbg})") || { BAD=1; return; }; x=("${NOERR[@]}"); [ $b = loop.dbg ] && x+=(-debug-runtime true)
    for p in array-copy-par fmtblocks; do ev_compile "$m" "$p.$b" "$q/$p.mlb" "${x[@]}" || BAD=1; done; done
  [ $BAD = 0 ] || return
  for p in 1 2 4; do for i in $(seq 1 $((2 * N))); do for b in main r315 loop; do
    ev_run "array-copy-par, procs $p, $b" '^same as expected$' "$q/acp.sh" "$B/array-copy-par.$b" @mpl procs $p --; done; done; done
  for p in 1 4; do for i in 1 2 3; do ev_run "array-copy-par, debug runtime, procs $p, loop" '^same as expected$' "$q/acp.sh" "$B/array-copy-par.loop.dbg" @mpl procs $p --; done; done
  EV_TLIMIT=300
  for p in 1 4; do for i in 1 2; do for b in main r315 loop; do for k in slice array; do
    ev_run "fmtblocks $k, procs $p, $b" '^all rounds right$' "$q/fmt.sh" 10 "$B/fmtblocks.$b" @mpl procs $p -- $k 10 "$n" 1000; done; done; done; done
  for i in 1 2 3; do ev_run "fmtblocks slice, debug runtime, procs 4, loop" '^all rounds right$' "$q/fmt.sh" 3 "$B/fmtblocks.loop.dbg" @mpl procs 4 -- slice 3 10000 1000; done
  cut -f1 "$EV_O/runs.tsv" | awk '!s[$0]++' > "$EV_O/rows.txt"
  while read -r r; do case $r in *", main") ev_row "$r" "wrong" ;; *) ev_row "$r" "right in every run"; allright "$r" || BAD=1 ;; esac; done < "$EV_O/rows.txt"
}
pcl_wit() {
  local b i p r c n=${PCL_N:-200}
  for b in main fix; do m=$(ev_mpl "$(build_of $b)") && ev_compile "$m" "wit.$b" "$TMPF/rbt-code/src/rbrepro.mlb" "${NOERR[@]}" && ev_compile "$m" "t3.$b" "$TMPF/pcl-wit/src/t3.mlb" "${NOERR[@]}" || { BAD=1; return; }; done
  for i in $(seq 1 "$n"); do for p in 4 8; do for b in main fix; do
    ev_run "witness, procs $p, $b" '^rbrepro wit .* rounds ' "$EV_O/bin/wit.$b" @mpl procs $p -- wit ${WIT:-200 5000}; done; done; done
  for i in $(seq 1 "${PCL_T:-10}"); do for c in "plain 2" "plain 4" "half 2"; do for b in main fix; do
    ev_run "t3 ${c% *}, procs ${c#* }, $b" '^t3 .* bad 0$' "$EV_O/bin/t3.$b" @mpl procs ${c#* } -- ${c% *} 12000 1000 2000 1000 left; done; done; done
  cut -f1 "$EV_O/runs.tsv" | awk '!s[$0]++' > "$EV_O/rows.txt"
  while read -r r; do case $r in *", main") ev_row "$r" "crashes in some runs" ;; *) ev_row "$r" "right in every run"; allright "$r" || BAD=1 ;; esac; done < "$EV_O/rows.txt"
}
case $NAME in
  rbt-code) rbt_code ;;
  pcl-wit) pcl_wit ;;
  rbt-suite) EX_FLAVOURS="rel dbg" pair examples examples examples main prim; REG_FLAGS="${NOERR[*]}" pair "regression suite" regsuite suite main prim ;;
  rbt-suitevibe) REG_FLAGS="-codegen $VIBE" pair "regression suite, $VIBE" regsuite suite acq prim ;;
  sqc-fix) sqc_fix ;;
  sqc-dbg) EV_TLIMIT=400; q="$TMPF/sqc-fix/src"; B="loop r315 loop84"
    for b in $B; do m=$(ev_mpl "sqc-$b") && ev_compile "$m" "array-copy-par.$b.dbg" "$q/array-copy-par.mlb" "${NOERR[@]}" -debug-runtime true || BAD=1; done
    if [ $BAD = 0 ]; then for i in $(seq 1 "${DBG_RUNS:-3}"); do for b in $B; do   # the output as it comes, so that a run stopped at the limit shows how far it got
        ev_run "array-copy-par, debug runtime, procs 1, $b" "^$(sed -n '$p' "$q/array-copy-par.expected.txt" | sed 's/[][().*]/\\&/g')\$" "$EV_O/bin/array-copy-par.$b.dbg" @mpl procs 1 --; done; done
      for b in $B; do o="array-copy-par, debug runtime, procs 1, $b"; ev_row "$o" "right in every run"; allright "$o" || BAD=1
        for f in "$EV_O"/runs/*procs_1__$b.*.txt; do cmp -s "$f" "$q/array-copy-par.expected.txt" || { ev_say "$(basename "$f"): $(wc -l < "$f") lines, not the expected output"; BAD=1; }; done; done
    fi; ev_note "CPU: $(grep -m1 'model name' /proc/cpuinfo 2>/dev/null | sed 's/.*: //')" ;;
  sqc-suite) EX_FLAVOURS="rel dbg" pair examples examples examples main loop; REG_FLAGS="${NOERR[*]}" pair "regression suite" regsuite suite main loop ;;
  *) echo "run.sh: unknown folder $NAME" >&2; exit 2 ;;
esac
ev_note "Builds (TEMPORARY, branch tmp-rbt): see the head of tmp/rbt-code/run.sh and common/refs.sh."
ev_finish
exit $BAD
