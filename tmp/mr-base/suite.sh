#!/usr/bin/env bash
# TEMPORARY (branch tmp-rest3305, not for merging). suite.sh FOLDER BUILD rel|dbg: BUILD (fork PRs on upstream main 330541cb9) on MPL's examples and
# MLton's regression suite (rel), or the suite on the debug runtime (dbg), against that main's results, kept in this folder (runs 53103278127
# and 53103280366, folders mm-suite-40 and mm-suitedbg-40; main's results were the same in every folder of those runs).
set -u
HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
. "$HERE/../../common/lib.sh"
NAME=$1; X=$2; K=$3; BAD=0; P=linux-$(uname -m)
ev_init "$NAME" "$X on upstream main 330541cb9, against that main: $K"
one() { # one LABEL TOOL TAG
  local r c rc t
  r=$(ev_mpl "$X") || { BAD=1; return; }
  "$EV_ROOT/common/$2.sh" run "$r" "$EV_O/$3" > "$EV_O/runs/$3.log" 2>&1
  [ -s "$EV_O/$3/results.txt" ] || { tail -20 "$EV_O/runs/$3.log" >&2; BAD=1; return; }
  cp "$EV_O/$3/results.txt" "$EV_O/runs/$3.results.txt"
  c=$("$EV_ROOT/common/$2.sh" compare "$HERE/$P/$3" "$EV_O/$3" 2>&1); rc=$?
  case $rc in 0) t="identical" ;; 3) t="different: $(echo "$c" | sed 1d | tr '\n' ';' | cut -c1-900)" ;; *) t="the comparison failed (exit $rc)"; BAD=1 ;; esac
  ev_row_text "$1, main against $X" "$t; $X: $(grep -c PASS "$EV_O/$3/results.txt") lines with PASS, main: $(grep -c PASS "$HERE/$P/$3/results.txt")" "identical"
}
if [ "$K" = rel ]; then EX_FLAVOURS="rel dbg" one examples examples examples; REG_FLAGS="" one "regression suite" regsuite suite
else REG_FLAGS="-debug-runtime true" one "regression suite, debug runtime" regsuite suitedbg; fi
ev_finish
exit $BAD
