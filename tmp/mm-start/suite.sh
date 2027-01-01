#!/usr/bin/env bash
# TEMPORARY (branch tmp-mm3305). suite.sh FOLDER BUILD suite|suitedbg: BUILD against main, both on upstream main 330541cb9: MPL's examples (release and
# debug) and MLton's regression suite, or the suite on the debug runtime.
set -u
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../common/lib.sh"
NAME=$1; X=$2; KIND_=$3; BAD=0
ev_init "$NAME" "$X with upstream main 330541cb9 merged in, against that main: $KIND_"
pair() { # pair LABEL TOOL TAG: main against X with common/TOOL.sh
  local lab=$1 tool=$2 tag=$3 s c rc r
  for s in main "$X"; do r=$(ev_mpl "$s") || { BAD=1; return; }
    "$EV_ROOT/common/$tool.sh" run "$r" "$EV_O/$tag/$s" > "$EV_O/runs/$tag-$s.log" 2>&1
    [ -s "$EV_O/$tag/$s/results.txt" ] && cp "$EV_O/$tag/$s/results.txt" "$EV_O/runs/$tag-$s.results.txt" || BAD=1; done
  c=$("$EV_ROOT/common/$tool.sh" compare "$EV_O/$tag/main" "$EV_O/$tag/$X" 2>&1); rc=$?
  case $rc in 0) r="identical" ;; 3) r="different: $(echo "$c" | sed 1d | tr '\n' ';' | cut -c1-600)" ;; *) r="the comparison failed (exit $rc)"; BAD=1 ;; esac
  ev_row_text "$lab, main against $X" "$r; $X: $(grep -c PASS "$EV_O/runs/$tag-$X.results.txt") lines with PASS, main: $(grep -c PASS "$EV_O/runs/$tag-main.results.txt")" "identical"
}
if [ "$KIND_" = suite ]; then EX_FLAVOURS="rel dbg" pair "examples" examples examples; REG_FLAGS="" pair "regression suite" regsuite suite
else REG_FLAGS="-debug-runtime true" pair "regression suite, debug runtime" regsuite suitedbg; fi
ev_finish
exit $BAD
