#!/usr/bin/env bash
# TEMPORARY (branch tmp-n4, not for merging): fix-atomics-version-test bc0f96c37 on upstream main 10112587c (build n4,
# defined in common/refs.sh on this branch: runtime/cenv.h picks the __atomic helpers for current GCC and clang),
# against upstream main 10112587c (build up-1011, "main"). Modelled on tmp-rbrebase's tmp/rb58-suite.
#   header    which atomics header the runner's gcc gets from main's version test and from the branch's
#   examples  MPL's 13 examples (common/examples.sh), release and debug runtimes, procs 1 and 4, on both, and main
#             against the fix run by run
#   suite     MLton's regression suite on both, compared test by test (common/regsuite.sh pair up-1011 n4), with
#             REG_FLAGS (default "-type-check true", as upstream's CI)
# Usage: ./run.sh    Settings: PARTS ("examples suite"), and those of common/lib.sh, common/examples.sh (EX_*) and
# common/regsuite.sh (REG_*).
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
PARTS=${PARTS:-header examples suite}
for p in $PARTS; do case $p in header|examples|suite) ;; *) ev_say "unknown part $p (header, examples, suite)"; exit 2 ;; esac; done
part() { case " $PARTS " in *" $1 "*) return 0 ;; esac; return 1; }
export REG_FLAGS=${REG_FLAGS--type-check true}
build_of() { case $1 in main) echo up-1011 ;; fix) echo n4 ;; esac; }

ev_init n4-suite "the atomics version test (fix-atomics-version-test) on 10112587c: header choice, MPL's examples and the regression suite against main"

if part header; then
  # main's test and the branch's, as in runtime/cenv.h, evaluated by the C compiler the builds use
  pick=$(printf '%s\n' '#if ((__GNUC__ >= 4) && (__GNUC_MINOR__ >= 8))' 'main=gte48' '#else' 'main=lt48' '#endif' \
    '#if (defined (__clang__) || (__GNUC__ > 4) || ((__GNUC__ == 4) && (__GNUC_MINOR__ >= 8)))' 'fix=gte48' '#else' 'fix=lt48' '#endif' \
    | ${CC:-gcc} -E -P - 2>&1 | grep -E '^(main|fix)=' | tr '\n' ' ')
  ver=$(${CC:-gcc} -dumpfullversion 2>/dev/null || ${CC:-gcc} -dumpversion)
  ev_row_text "atomics header, ${CC:-gcc} $ver" "${pick% }" "main=lt48 fix=gte48"
fi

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
  "$EV_ROOT/common/regsuite.sh" pair up-1011 n4 "$EV_O/suite" > "$EV_O/suite.log" 2>&1; rc=$?
  for s in main fix; do
    d=$(ls -d "$EV_O"/suite/$([ $s = main ] && echo A || echo B)-* 2>/dev/null | head -1)
    if [ -n "$d" ] && [ -r "$d/results.txt" ]; then
      n=$(grep -c . "$d/results.txt"); np=$(awk '$2 == "PASS"' "$d/results.txt" | grep -c .)
      other=$(awk '$2 != "PASS" { s = $1 " " $2; for (i = 3; i <= NF; i++) s = s " " $i; print s }' "$d/results.txt" | tr '\n' ';' | sed 's/;$//; s/;/; /g')
      ev_row_text "regression suite, $s" "$np PASS of $n tests${other:+; not PASS: $other}" "-"
    else
      ev_row_text "regression suite, $s" "no results.txt (suite.log)" "-"
    fi
  done
  case $rc in
    0) t="identical, test by test ($(sed -n '1s/.*(\([0-9]* tests\)).*/\1/p' "$EV_O/suite/compare.txt"))" ;;
    3) t="different: $(( $(grep -c . "$EV_O/suite/compare.txt" 2>/dev/null || echo 1) - 1 )) tests: $(sed 1d "$EV_O/suite/compare.txt" | sed 's/^ *//' | tr '\n' ';' | sed 's/;$//; s/;/; /g')" ;;
    *) t="the suite didn't finish (exit $rc; suite.log)" ;;
  esac
  ev_row_text "regression suite, main against the fix" "$t" "identical"
  mkdir -p "$EV_O/runs/suite"; cp "$EV_O/suite.log" "$EV_O/runs/"
  for f in "$EV_O"/suite/compare.txt "$EV_O"/suite/*/results.txt "$EV_O"/suite/*/results.tsv "$EV_O"/suite/*/info.txt; do
    [ -r "$f" ] && cp "$f" "$EV_O/runs/suite/$(basename "$(dirname "$f")").$(basename "$f")"; done
  ev_note "suite: MLton's regression suite (common/regsuite.sh pair up-1011 n4, flags ${REG_FLAGS:-none}${REG_TESTS:+, tests $REG_TESTS}); each side's results.txt and the comparison in out/runs/suite/."
fi

ev_note "Builds (TEMPORARY, branch tmp-n4): main = upstream 10112587c (up-1011); fix = fix-atomics-version-test bc0f96c37 (n4), one commit on 10112587c."
ev_finish
