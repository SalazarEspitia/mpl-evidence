#!/usr/bin/env bash
# TEMPORARY (branch tmp-lgcts, not for merging): fork PR 83, fix-lgc-tospace-entry 09671243c (build lgcts: the local
# collection keeps a remembered entry whose PIN_ANY object is already in to-space), against upstream main 5a90702f0
# (build up-5a90, "main"). Modelled on tmp-ccsus's tmp/ccsus-*.
#   examples  MPL's 13 examples (common/examples.sh), release and debug runtimes, procs 1 and 4, on both, and main
#             against the fix run by run
#   suite     MLton's regression suite on both, compared test by test, with REG_FLAGS (default "-type-check true",
#             as upstream's CI)
#   suitedbg  the same with "-debug-runtime true"
#   stress    src/ccsusd.sml (release, procs 4): a cousin task reads cells that the array's owner stores while the
#             owner's heap is collected, keeps them, and checks them after the owner has overwritten those slots;
#             the rounds run inside a par, so no ref is in the depth-0 heap. A wrong cell is reported on stderr
#             (round, phase, slot, contents). Main fails it rarely (the dropped entry); the fix shouldn't. Modes
#             early (STRESS_EARLY runs per build) and late (STRESS_LATE), interleaved. Not on the debug runtime:
#             MPLLang/mpl#286.
# The same script runs in six folders, which differ only in their default PARTS and manifest: lgcts-ex-suite
# (examples suite), lgcts-suitedbg (suitedbg), and lgcts-stress1 and lgcts-stress2 (stress, the same runs twice, so
# that each folder's job ends within the workflow's 90 minutes); lgcts-c3stress1 and lgcts-c3stress2 run the stress
# part with combo3 (c3: main + fork PRs 30, 31, 45, 52, 55, 56, 46, the open fixes of the crashes this test also
# shows) as "main" and combo3 + the fix (c3lgcts) as "fix".
# Usage: ./run.sh    Settings: PARTS (the folder's parts), STRESS_EARLY (default 600), STRESS_LATE (default 50),
# and those of common/lib.sh, common/examples.sh (EX_*) and common/regsuite.sh (REG_*).
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
NAME=$(basename "$HERE")
case $NAME in
  lgcts-ex-suite) DEF_PARTS="examples suite"; what="examples and regression suite" ;;
  lgcts-suitedbg) DEF_PARTS="suitedbg"; what="regression suite on the debug runtime" ;;
  lgcts-stress1|lgcts-stress2) DEF_PARTS="stress"; what="a stress test" ;;
  lgcts-c3stress1|lgcts-c3stress2) DEF_PARTS="stress"; what="a stress test, both builds on combo3" ;;
  *) echo "run.sh: unknown folder $NAME" >&2; exit 2 ;;
esac
PARTS=${PARTS:-$DEF_PARTS}
for p in $PARTS; do case $p in examples|suite|suitedbg|stress) ;; *) ev_say "unknown part $p (examples, suite, suitedbg, stress)"; exit 2 ;; esac; done
part() { case " $PARTS " in *" $1 "*) return 0 ;; esac; return 1; }
STRESS_EARLY=${STRESS_EARLY:-600}
STRESS_LATE=${STRESS_LATE:-50}
# lgcts-c3stress*: "main" is combo3 (main with the open fixes of the same crash family) and "fix" is combo3 + the fix
case $NAME in
  lgcts-c3stress*) build_of() { case $1 in main) echo c3 ;; fix) echo c3lgcts ;; esac; } ;;
  *) build_of() { case $1 in main) echo up-5a90 ;; fix) echo lgcts ;; esac; } ;;
esac

ev_init "$NAME" "Keep the to-space entry of an entangled pin (fork PR 83): $what against main"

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

# suite_pair TAG LABEL FLAGS: both builds, compared test by test
suite_pair() {
  local tag=$1 label=$2 flags=$3 s d n np other rc t
  for s in main fix; do
    REG_FLAGS=$flags "$EV_ROOT/common/regsuite.sh" run "$(build_of $s)" "$EV_O/$tag/$s" > "$EV_O/$tag-$s.log" 2>&1
  done
  "$EV_ROOT/common/regsuite.sh" compare "$EV_O/$tag/main" "$EV_O/$tag/fix" > "$EV_O/$tag/compare.txt" 2>&1; rc=$?
  for s in main fix; do
    d=$EV_O/$tag/$s
    if [ -r "$d/results.txt" ]; then
      n=$(grep -c . "$d/results.txt"); np=$(awk '$2 == "PASS"' "$d/results.txt" | grep -c .)
      other=$(awk '$2 != "PASS" { s = $1 " " $2; for (i = 3; i <= NF; i++) s = s " " $i; print s }' "$d/results.txt" | tr '\n' ';' | sed 's/;$//; s/;/; /g')
      ev_row_text "$label, $s" "$np PASS of $n tests${other:+; not PASS: $other}" "-"
    else
      ev_row_text "$label, $s" "no results.txt ($tag-$s.log)" "-"
    fi
  done
  case $rc in
    0) t="identical, test by test" ;;
    3) t="different: $(( $(grep -c . "$EV_O/$tag/compare.txt" 2>/dev/null || echo 1) - 1 )) tests: $(sed 1d "$EV_O/$tag/compare.txt" | sed 's/^ *//' | tr '\n' ';' | sed 's/;$//; s/;/; /g')" ;;
    *) t="the comparison failed (exit $rc; $tag/compare.txt)" ;;
  esac
  ev_row_text "$label, main against the fix" "$t" "identical"
  mkdir -p "$EV_O/runs/$tag"; cp "$EV_O"/$tag-*.log "$EV_O/runs/"
  for f in "$EV_O"/$tag/compare.txt "$EV_O"/$tag/*/results.txt "$EV_O"/$tag/*/results.tsv "$EV_O"/$tag/*/info.txt; do
    [ -r "$f" ] && cp "$f" "$EV_O/runs/$tag/$(basename "$(dirname "$f")").$(basename "$f")"; done
  ev_note "$label: MLton's regression suite on both builds, each from its own regression/ folder (common/regsuite.sh run, flags ${flags:-none}${REG_TESTS:+, tests $REG_TESTS}); each side's results.txt and the comparison in out/runs/$tag/."
}
part suite && suite_pair suite "regression suite" "${REG_FLAGS--type-check true}"
part suitedbg && suite_pair suitedbg "debug regression suite" "-debug-runtime true"

if part stress; then
  : > "$EV_O/stress-counts.tsv"
  for s in main fix; do ev_compile "$(ev_mpl "$(build_of $s)")" "ccsusd.$s" "$HERE/src/ccsusd.mlb" || exit 1; done
  # stress_one MODE I: one run of each build, main first
  stress_one() {
    local mode=$1 i=$2 s row n out c e
    for s in main fix; do
      row="ccsusd $mode, $s"
      n=$(awk -F'\t' -v r="$row" '$1 == r' "$EV_O/runs.tsv" | grep -c . || true); n=$((n + 1))
      out=$EV_O/runs/$(echo "$row" | tr -c 'A-Za-z0-9._\n-' '_').$n.txt
      EV_TLIMIT=300 ev_run "$row" '^rounds [0-9]+ exercised [1-9][0-9]* wrong 0$' "$EV_O/bin/ccsusd.$s" @mpl procs 4 -- $mode 20000 4000000 10
      c=$(grep -a -m1 '^ccs ' "$out" 2>/dev/null)
      e=$(sed -nE 's/^rounds [0-9]+ exercised ([0-9]+) wrong ([0-9]+)$/\1 \2/p' "$out" 2>/dev/null)
      printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$s" "$mode" "$i" "$EV_RES" "${e:--}" "${c:--}" >> "$EV_O/stress-counts.tsv"
      grep -a '^WRONG ' "$out" 2>/dev/null | sed "s|^|$row run $n: |" >> "$EV_O/wrong-cells.txt"
    done
  }
  # the late runs spread among the early ones
  every=$(( STRESS_LATE > 0 ? (STRESS_EARLY + STRESS_LATE - 1) / STRESS_LATE : 0 ))
  late=0
  for i in $(seq 1 "$STRESS_EARLY"); do
    stress_one early "$i"
    if [ "$every" -gt 0 ] && [ $(( i % every )) = 0 ] && [ "$late" -lt "$STRESS_LATE" ]; then late=$((late + 1)); stress_one late "$late"; fi
  done
  while [ "$late" -lt "$STRESS_LATE" ]; do late=$((late + 1)); stress_one late "$late"; done
  for mode in early late; do for s in main fix; do ev_row "ccsusd $mode, $s" "right in every run"; done; done
  ent() { awk -F'\t' -v s="$1" '$1 == s && $6 != "-" { split($6, a, " "); print a[6] }' "$EV_O/stress-counts.tsv" | sort -n \
    | awk '{ v[NR] = $1 } END { if (NR == 0) print "-"; else print v[int((NR + 1) / 2)] }'; }
  ev_row_text "entanglements per run (median), main / fix" "$(ent main) / $(ent fix)" "-"
  ex=$(awk -F'\t' '$5 != "-" { split($5, a, " "); if (a[1] < 10) n++ } END { print n + 0 }' "$EV_O/stress-counts.tsv")
  ev_row_text "stress runs with fewer than 10 of 10 rounds exercised" "$ex of $(grep -c . "$EV_O/stress-counts.tsv")" "-"
  wc=$(grep -c . "$EV_O/wrong-cells.txt" 2>/dev/null || true)
  ev_row_text "wrong cells reported (WRONG lines), all runs" "${wc:-0}; in out/runs/wrong-cells.txt" "-"
  cp "$EV_O/stress-counts.tsv" "$EV_O/runs/"; [ -r "$EV_O/wrong-cells.txt" ] && cp "$EV_O/wrong-cells.txt" "$EV_O/runs/"
  ev_note "stress: ccsusd, release, procs 4, MODE 20000 4000000 10 (N cells, STEPS stores, ROUNDS); $STRESS_EARLY early and $STRESS_LATE late runs per build, main and the fix alternating; each run's counts (exercised wrong; ccs, suspects_marked, entanglements, local_gcs) in out/runs/stress-counts.tsv, each wrong cell in out/runs/wrong-cells.txt."
fi

case $NAME in
  lgcts-c3stress*) ev_note "Builds (TEMPORARY, branch tmp-lgcts): main = combo3 (c3: upstream 5a90702f0 + fork PRs 30, 31, 45, 52, 55, 56, 46); the fix = combo3 + fix-lgc-tospace-entry 09671243c (c3lgcts, fork PR 83)." ;;
  *) ev_note "Builds (TEMPORARY, branch tmp-lgcts): main = upstream 5a90702f0 (up-5a90); the fix = fix-lgc-tospace-entry 09671243c (lgcts, fork PR 83), on 5a90702f0." ;;
esac
ev_finish
