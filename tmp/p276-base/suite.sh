#!/usr/bin/env bash
# TEMPORARY (branch tmp-276, not for merging). suite.sh FOLDER rel|dbg: PR 276's new version and the main it is merged with, on MPL's examples
# and MLton's regression suite (rel), or the suite on the debug runtime (dbg), both run here and compared.
set -u
HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
. "$HERE/../../common/lib.sh"
NAME=$1; K=$2; BAD=0
ev_init "$NAME" "PR 276 on PO_workList against upstream main cb1dd50de: $K"
one() { # one LABEL TOOL TAG
  local b r c rc t
  for b in up-cb1d p276; do
    r=$(ev_mpl "$b") || { BAD=1; return; }
    "$EV_ROOT/common/$2.sh" run "$r" "$EV_O/$3-$b" > "$EV_O/runs/$3-$b.log" 2>&1
    [ -s "$EV_O/$3-$b/results.txt" ] || { tail -20 "$EV_O/runs/$3-$b.log" >&2; BAD=1; return; }
    cp "$EV_O/$3-$b/results.txt" "$EV_O/runs/$3-$b.results.txt"
  done
  c=$("$EV_ROOT/common/$2.sh" compare "$EV_O/$3-up-cb1d" "$EV_O/$3-p276" 2>&1); rc=$?
  case $rc in 0) t="identical" ;; 3) t="different: $(echo "$c" | sed 1d | tr '\n' ';' | cut -c1-900)" ;; *) t="the comparison failed (exit $rc)"; BAD=1 ;; esac
  ev_row_text "$1" "$t; 276: $(grep -c PASS "$EV_O/$3-p276/results.txt") lines with PASS, main: $(grep -c PASS "$EV_O/$3-up-cb1d/results.txt")" "identical"
}
if [ "$K" = rel ]; then EX_FLAVOURS="rel dbg" one examples examples examples; REG_FLAGS="" one "regression suite" regsuite suite
else REG_FLAGS="-debug-runtime true" one "regression suite, debug runtime" regsuite suitedbg; fi
ev_finish
exit $BAD
