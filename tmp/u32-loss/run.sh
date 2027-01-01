#!/usr/bin/env bash
# TEMPORARY (branch tmp-u32, not for merging): checks on upstream main 330541cb9. The folder's name chooses what runs:
#   u32-loss       PR 316 with its field as uint32_t (fix) against main: the program of findings/cc-filter-depth and its control; the fix on the debug runtime too
#   u32-heartbeat  a large live heap in the debug runtime at the default heartbeat: main before PR 320 (old), fork PR 84 (p84), main now (new)
#   u32-boot       fork PR 23's programs (no scheduler; work before it; calls from C), main before PR 321 (old) and now (new): the peak memory
#   u32-callc      the same calls from C, and nested ones (C to ML to C to ML), on main now and on it with fork PR 23, 34 or 35, or with PR 35's stack of idle workers alone (workers)
#   u32-suite      MPL's examples (release and debug) and MLton's regression suite, main against the fix; u32-suitedbg: the suite on the debug runtime; u32-suitecw: as u32-suite, main against workers
# Settings: RUNS (20, the u32-loss rows), and those of common/lib.sh, examples.sh (EX_*) and regsuite.sh (REG_*).
set -u
SRC=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/src
. "$SRC/../../../common/lib.sh"
NAME=${U32_FOLDER:-u32-loss}; N=${RUNS:-20}; BAD=0
ev_init "$NAME" "Checks on upstream main 330541cb9: $NAME"
build_of() { case $1 in main|new) echo up-3305 ;; fix) echo u32-fix ;; old) echo up-45d6 ;; p84) echo dbghb-45d6 ;; pr23) echo bt-23 ;; pr34) echo bt-34 ;; pr35) echo bt-35 ;; workers) echo cw-3305 ;; esac; }
comp() { # comp OUT BUILD MLB ["FLAGS"] [FILE.c]
  local m; m=$(ev_mpl "$(build_of "$2")") || { BAD=1; return 1; }
  # shellcheck disable=SC2086
  ( cd "$SRC" && "$m" ${4:-} -output "$EV_O/bin/$1" "$3" ${5:-} "$EV_ROOT/common/segvbt.c" ) > "$EV_O/bin/$1.compile.log" 2>&1 \
    || { ev_say "compile failed: $1"; tail -20 "$EV_O/bin/$1.compile.log" >&2; BAD=1; return 1; }
}
case $NAME in
u32-loss)
  EV_TLIMIT=60
  for b in main fix; do for p in onecc oneccctl; do comp "$p.$b" "$b" "$p.mlb" || exit 1; done; done
  comp onecc.fixdbg fix onecc.mlb "-debug-runtime true" || exit 1
  for i in $(seq 1 "$N"); do for p in 2 4; do for b in main fix; do ev_run "one collection, procs $p: $b" '^right$' "$EV_O/bin/onecc.$b" @mpl procs $p --; done; done; done
  for i in $(seq 1 $(( (N + 1) / 2 ))); do for b in main fix; do ev_run "control, procs 4: $b" '^right$' "$EV_O/bin/oneccctl.$b" @mpl procs 4 --; done
    ev_run "one collection, debug runtime, procs 4: fix" '^right$' "$EV_O/bin/onecc.fixdbg" @mpl procs 4 --; done
  for p in 2 4; do ev_row "one collection, procs $p: main" "wrong or crashed in nearly every run"; ev_row "one collection, procs $p: fix" "right"; done
  ev_row "control, procs 4: main" "right"; ev_row "control, procs 4: fix" "right"; ev_row "one collection, debug runtime, procs 4: fix" "right" ;;
u32-heartbeat)
  for b in old p84 new; do comp "bigheap.$b" "$b" bigheap.mlb "-debug-runtime true" || exit 1; done
  for i in 1 2 3; do for b in old p84 new; do EV_TLIMIT=90 ev_run "100 MB live: $b" '^bigheap .* len ok' "$EV_O/bin/bigheap.$b" @mpl procs 4 -- 100 40; done
    for b in p84 new; do EV_TLIMIT=300 ev_run "300 MB live: $b" '^bigheap .* len ok' "$EV_O/bin/bigheap.$b" @mpl procs 4 -- 300 40; done; done
  ev_row "100 MB live: old" "hung"; for s in 100 300; do for b in p84 new; do ev_row "$s MB live: $b" "right"; done; done
  for s in 100 300; do for b in p84 new; do ev_row_text "$s MB live, $b: median time" "$(ev_median "$s MB live: $b" right) ms" "-"; done; done ;;
u32-boot)
  EV_TLIMIT=120
  for b in old new; do comp "loop.$b" "$b" loop.mlb && comp "boot.$b" "$b" boot.mlb && comp "export.$b" "$b" export.mlb "" export.c || exit 1; done
  for p in loop boot export; do for n in 1 4; do for b in old new; do
    for i in 1 2 3; do ev_run "$p, procs $n: $b" '^[0-9]' "$EV_O/bin/$p.$b" @mpl procs $n --; done
    ev_row "$p, procs $n: $b" "right"
    ev_row_text "$p, procs $n: $b: peak memory" "$(awk -F'\t' -v r="$p, procs $n: $b" '$1 == r { printf "%s%s", s, $5; s = ", " }' "$EV_O/runs.tsv") MB" "-"; done; done; done ;;
u32-callc)
  EV_TLIMIT=120; B="new pr23 pr34 pr35 workers"
  for b in $B; do comp "export.$b" "$b" export.mlb "" export.c && comp "nestleak.$b" "$b" nestleak.mlb "" nestleak.c || exit 1; done
  hh() { grep -a 'num hh currently in use' "$1" | awk '{ s += $NF } END { print (NR ? s : "-") }'; }
  peaks() { awk -F'\t' -v r="$1" '$1 == r { printf "%s%s", s, $5; s = ", " }' "$EV_O/runs.tsv"; }
  for p in 1 4; do
    for b in $B; do for i in 1 2; do ev_run "calls from C, procs $p: $b" '^10000000 ' "$EV_O/bin/export.$b" @mpl procs $p --; done
      ev_row "calls from C, procs $p: $b" "-"; ev_row_text "calls from C, procs $p: $b: peak memory" "$(peaks "calls from C, procs $p: $b") MB" "-"; done
    for k in 1 5 10; do for b in $B; do l="nested calls, $((k * 100)) outer, procs $p: $b"
      for i in 1 2; do ev_run "$l" "^$((k * 100)) " "$EV_O/bin/nestleak.$b" @mpl procs $p gc-summary -- $k; done
      ev_row "$l" "right"; h=""; for f in "$EV_O/runs/$(echo "$l" | tr -c 'A-Za-z0-9._\n-' '_')".*.txt; do h="$h $(hh "$f")"; done
      ev_row_text "$l: heaps in use; peak memory" "$h; $(peaks "$l") MB" "-"; done; done
  done ;;
u32-suite|u32-suitedbg|u32-suitecw)
  X=fix; [ "$NAME" = u32-suitecw ] && X=workers
  pair() { # pair LABEL TOOL TAG: main against the fix with common/TOOL.sh
    local lab=$1 tool=$2 tag=$3 s c rc r
    for s in main $X; do r=$(ev_mpl "$(build_of "$s")") || { BAD=1; return; }
      "$EV_ROOT/common/$tool.sh" run "$r" "$EV_O/$tag/$s" > "$EV_O/runs/$tag-$s.log" 2>&1
      [ -s "$EV_O/$tag/$s/results.txt" ] && cp "$EV_O/$tag/$s/results.txt" "$EV_O/runs/$tag-$s.results.txt" || BAD=1; done
    c=$("$EV_ROOT/common/$tool.sh" compare "$EV_O/$tag/main" "$EV_O/$tag/$X" 2>&1); rc=$?
    case $rc in 0) r="identical" ;; 3) r="different: $(echo "$c" | sed 1d | tr '\n' ';' | cut -c1-600)" ;; *) r="the comparison failed (exit $rc)"; BAD=1 ;; esac
    ev_row_text "$lab, main against $X" "$r; $X: $(grep -c PASS "$EV_O/runs/$tag-$X.results.txt") lines with PASS, main: $(grep -c PASS "$EV_O/runs/$tag-main.results.txt")" "identical"
  }
  if [ "$NAME" != u32-suitedbg ]; then EX_FLAVOURS="rel dbg" pair "examples" examples examples; REG_FLAGS="" pair "regression suite" regsuite suite
  else REG_FLAGS="-debug-runtime true" pair "regression suite, debug runtime" regsuite suitedbg; fi ;;
*) echo "run.sh: unknown folder $NAME" >&2; exit 2 ;;
esac
ev_note "TEMPORARY (branch tmp-u32). new/main = upstream 330541cb9; fix = the same with PR 316's new head 8c61c90ce; old = upstream 45d66a4e0; p84 = old with fork PR 84; pr23, pr34, pr35 = new with that fork PR; workers = new with PR 35's stack of idle workers alone (27268c813)."
ev_finish
exit $BAD
