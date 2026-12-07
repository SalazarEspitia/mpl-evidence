#!/usr/bin/env bash
# TEMPORARY (branch tmp-seqcopy, not for merging): fork PR 60, fix-seqcopy-barrier be0a84d49 (build sqc: the runtime
# copies pointers through the read and write barriers in GC_sequenceCopy, and the regression test
# regression/array-copy-par), against upstream main 3c6935eb2 (build m3c, "main"). Modelled on tmp-rbrel's
# tmp/rbrel-suite.
#   examples  MPL's 13 examples (common/examples.sh), release and debug runtimes, procs 1 and 4, on both, and main
#             against the fix run by run
#   suite     MLton's regression suite on both, from the fix's regression/ folder (so main runs the new test too),
#             compared test by test, with REG_FLAGS (default "-type-check true", as upstream's CI)
# Usage: ./run.sh    Settings: PARTS ("examples suite"), and those of common/lib.sh, common/examples.sh (EX_*) and
# common/regsuite.sh (REG_*).
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
PARTS=${PARTS:-examples suite}
for p in $PARTS; do case $p in examples|suite) ;; *) ev_say "unknown part $p (examples, suite)"; exit 2 ;; esac; done
part() { case " $PARTS " in *" $1 "*) return 0 ;; esac; return 1; }
export REG_FLAGS=${REG_FLAGS--type-check true}
build_of() { case $1 in main) echo m3c ;; fix) echo sqc ;; esac; }

ev_init seqcopy-suite "Array.copy through the barriers (fork PR 60): MPL's examples and the regression suite against main"

if part examples; then
  for s in main fix; do
    "$EV_ROOT/common/examples.sh" run "$(build_of $s)" "$EV_O/examples-$s" > "$EV_O/examples-$s.log" 2>&1 \
      || ev_say "examples ($s): common/examples.sh ended with an error (see $EV_O/examples-$s.log)"
    if [ -r "$EV_O/examples-$s/results.tsv" ]; then
      awk -F'\t' -v row="examples, $s" 'NR > 1 { res = ($4 == "PASS") ? "right" : "crashed"; d = ($4 == "PASS") ? "" : $1 " procs " $2 " " $3 ": " $5
        printf "%s\t%s\t%s\t%s\t%s\t%s\n", row, res, $6, d, $7, 0 }' "$EV_O/examples-$s/results.tsv" >> "$EV_O/runs.tsv"
    fi
    ev_row "examples, $s" "13 of 13 pass in each flavour (release, debug) and processor count (1, 4): 52 runs"
  done
  cmpres=$("$EV_ROOT/common/examples.sh" compare "$EV_O/examples-main" "$EV_O/examples-fix" 2>&1)
  first=$(echo "$cmpres" | head -1 | sed -E 's/: .*//')
  diffs=$(echo "$cmpres" | sed 1d | sed 's/^ *//' | tr '\n' ';' | sed 's/;$//; s/;/; /g')
  ev_row_text "examples, main against the fix, run by run" "$first${diffs:+: $diffs}" "identical"
  mkdir -p "$EV_O/runs"; cp "$EV_O"/examples-*.log "$EV_O/runs/" 2>/dev/null
  for s in main fix; do [ -r "$EV_O/examples-$s/results.txt" ] && cp "$EV_O/examples-$s/results.txt" "$EV_O/runs/examples-$s.results.txt"; done
  ev_note "examples: MPL's 13 examples with upstream's examples workflow's commands and outputs (common/examples.sh), flavours ${EX_FLAVOURS:-rel dbg}, procs ${EX_PROCS:-1 4}."
fi

if part suite; then
  # the fix first, from its own regression/ folder; then main from the same folder, so both run array-copy-par
  "$EV_ROOT/common/regsuite.sh" run sqc "$EV_O/suite/B-sqc" > "$EV_O/suite-fix.log" 2>&1
  src=$(sed -n 's/^suite: //p' "$EV_O/suite/B-sqc/info.txt" 2>/dev/null)
  if [ -n "$src" ] && [ -d "$src" ]; then
    REG_SRC=$src "$EV_ROOT/common/regsuite.sh" run m3c "$EV_O/suite/A-m3c" > "$EV_O/suite-main.log" 2>&1
  else
    ev_say "suite: no regression/ folder from the fix's run (suite-fix.log)"
  fi
  "$EV_ROOT/common/regsuite.sh" compare "$EV_O/suite/A-m3c" "$EV_O/suite/B-sqc" > "$EV_O/suite/compare.txt" 2>&1; rc=$?
  for s in main fix; do
    d=$EV_O/suite/$([ $s = main ] && echo A-m3c || echo B-sqc)
    if [ -r "$d/results.txt" ]; then
      n=$(grep -c . "$d/results.txt"); np=$(awk '$2 == "PASS"' "$d/results.txt" | grep -c .)
      other=$(awk '$2 != "PASS" { s = $1 " " $2; for (i = 3; i <= NF; i++) s = s " " $i; print s }' "$d/results.txt" | tr '\n' ';' | sed 's/;$//; s/;/; /g')
      ev_row_text "regression suite, $s" "$np PASS of $n tests${other:+; not PASS: $other}" "-"
      acp=$(awk '$1 == "array-copy-par" { s = $2; for (i = 3; i <= NF; i++) s = s " " $i; print s }' "$d/results.txt")
      ev_row_text "array-copy-par, $s" "${acp:-not run}" "$([ $s = fix ] && echo PASS || echo 'DIFF (a crash)')"
    else
      ev_row_text "regression suite, $s" "no results.txt (suite-$s.log)" "-"
    fi
  done
  case $rc in
    0) t="identical, test by test" ;;
    3) t="different: $(( $(grep -c . "$EV_O/suite/compare.txt" 2>/dev/null || echo 1) - 1 )) tests: $(sed 1d "$EV_O/suite/compare.txt" | sed 's/^ *//' | tr '\n' ';' | sed 's/;$//; s/;/; /g')" ;;
    *) t="the comparison failed (exit $rc; suite/compare.txt)" ;;
  esac
  ev_row_text "regression suite, main against the fix" "$t" "different: 1 tests: array-copy-par"
  mkdir -p "$EV_O/runs/suite"; cp "$EV_O"/suite-*.log "$EV_O/runs/"
  for f in "$EV_O"/suite/compare.txt "$EV_O"/suite/*/results.txt "$EV_O"/suite/*/results.tsv "$EV_O"/suite/*/info.txt; do
    [ -r "$f" ] && cp "$f" "$EV_O/runs/suite/$(basename "$(dirname "$f")").$(basename "$f")"; done
  ev_note "suite: MLton's regression suite from the fix's regression/ folder on both builds (common/regsuite.sh run, flags ${REG_FLAGS:-none}${REG_TESTS:+, tests $REG_TESTS}); each side's results.txt and the comparison in out/runs/suite/."
fi

ev_note "Builds (TEMPORARY, branch tmp-seqcopy): main = upstream 3c6935eb2 (m3c); the fix = fix-seqcopy-barrier be0a84d49 (sqc, fork PR 60), on 3c6935eb2."
ev_finish
