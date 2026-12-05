#!/usr/bin/env bash
# TEMPORARY (branch tmp-rbacq): fix-rb-fastpath-acquire faf05bc08 (acq), the read barrier fast path's acquire field load, against upstream main
# ad125186b (ad12, "main"). A separate folder from rbacq-tmp/ so that each
# stays under the folder job's time limit.
#   suite     MLton's regression suite on both, compared test by test (common/regsuite.sh pair), with REG_FLAGS
#             (default "-type-check true", as upstream's CI)
#   examples  MPL's 13 examples (common/examples.sh), release and debug runtimes, procs 1 and 4, on both, and main
#             against acq run by run
# Usage: ./run.sh    Settings: PARTS ("suite examples"), and those of common/lib.sh, common/examples.sh (EX_*) and
# common/regsuite.sh (REG_*).
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../common/lib.sh"
PARTS=${PARTS:-suite examples}
part() { case " $PARTS " in *" $1 "*) return 0 ;; esac; return 1; }
export REG_FLAGS=${REG_FLAGS--type-check true}
ev_init sacq-tmp "The read barrier fast path's acquire field load: the regression suite and the examples on main and the branch"
if part examples; then
  for s in main acq; do
    r=$s; [ $s = main ] && r=ad12
    "$EV_ROOT/common/examples.sh" run "$r" "$EV_O/examples-$s" > "$EV_O/examples-$s.log" 2>&1 \
      || ev_say "examples ($s): common/examples.sh ended with an error (see $EV_O/examples-$s.log)"
    if [ -r "$EV_O/examples-$s/results.tsv" ]; then
      awk -F'\t' -v row="examples, $s" 'NR > 1 { res = ($4 == "PASS") ? "right" : "crashed"; d = ($4 == "PASS") ? "" : $1 " procs " $2 " " $3 ": " $5
        printf "%s\t%s\t%s\t%s\t%s\t%s\n", row, res, $6, d, $7, 0 }' "$EV_O/examples-$s/results.tsv" >> "$EV_O/runs.tsv"
    fi
    ev_row "examples, $s" "13 of 13 pass in each flavour (release, debug) and processor count (1, 4): 52 runs"
  done
  cmpres=$("$EV_ROOT/common/examples.sh" compare "$EV_O/examples-main" "$EV_O/examples-acq" 2>&1 | head -1)
  ev_row_text "examples, main against acq, run by run" "$(echo "$cmpres" | sed -E 's/: .*//')" "identical"
  mkdir -p "$EV_O/runs"; cp "$EV_O"/examples-*.log "$EV_O/runs/" 2>/dev/null
  for s in main acq; do [ -r "$EV_O/examples-$s/results.txt" ] && cp "$EV_O/examples-$s/results.txt" "$EV_O/runs/examples-$s.results.txt"; done
  ev_note "examples: MPL's 13 examples with upstream's examples workflow's commands and outputs (common/examples.sh), flavours ${EX_FLAVOURS:-rel dbg}, procs ${EX_PROCS:-1 4}."
fi
if part suite; then
  "$EV_ROOT/common/regsuite.sh" pair ad12 acq "$EV_O/suite" > "$EV_O/suite.log" 2>&1; rc=$?
  case $rc in 0) t="identical, test by test" ;; 3) t="different: $(( $(grep -c . "$EV_O/suite/compare.txt" 2>/dev/null || echo 1) - 1 )) tests (suite/compare.txt)" ;; *) t="the suite didn't finish (exit $rc; suite.log)" ;; esac
  ev_row_text "regression suite, main against acq" "$t" "identical"
  mkdir -p "$EV_O/runs/suite"; cp "$EV_O/suite.log" "$EV_O/runs/"
  for f in "$EV_O"/suite/compare.txt "$EV_O"/suite/*/results.txt "$EV_O"/suite/*/info.txt; do
    [ -r "$f" ] && cp "$f" "$EV_O/runs/suite/$(basename "$(dirname "$f")").$(basename "$f")"; done
  ev_note "suite: MLton's regression suite (common/regsuite.sh pair ad12 acq, flags ${REG_FLAGS:-none}${REG_TESTS:+, tests $REG_TESTS}); each side's results.txt and the comparison in out/runs/suite/."
fi
ev_note "Builds: main = upstream ad125186b; acq = fix-rb-fastpath-acquire faf05bc08 (on ad125186b)."
ev_finish
