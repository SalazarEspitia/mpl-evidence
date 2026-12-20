#!/usr/bin/env bash
# TEMPORARY (branch tmp-ccsus, not for merging): fork PR 82, fix-cc-chain-suspect 7a1d6f4f5 (build ccs: the write
# barrier doesn't mark a suspect for a pointer into the newer heap of a CC chain), against upstream main 5a90702f0
# (build up-5a90, "main"). Modelled on tmp-seqcopy's tmp/seqcopy-suite.
#   examples  MPL's 13 examples (common/examples.sh), release and debug runtimes, procs 1 and 4, on both, and main
#             against the fix run by run
#   suite     MLton's regression suite on both, compared test by test, with REG_FLAGS (default "-type-check true",
#             as upstream's CI)
#   suitedbg  the same with "-debug-runtime true"
#   stress    src/ccsus.sml and src/ccsusn.sml (release, procs 4): a cousin task reads cells that the array's owner
#             stores while the owner's heap is collected, keeps them, and checks them after the owner has
#             overwritten those slots. ccsus makes each round's ref in top-level code, where the first rounds' refs
#             can be in the depth-0 heap (whose reads aren't managed); ccsusn runs the rounds inside a par. Each run
#             prints its suspect marks; the fix should mark fewer. Not on the debug runtime: MPLLang/mpl#286.
# The same script runs in four folders, which differ only in their default PARTS and manifest: ccsus-suite (all
# four parts), and ccsus-ex-suite (examples suite), ccsus-suitedbg (suitedbg) and ccsus-stress (stress, 30 runs), which
# split ccsus-suite so that each folder's job ends within the workflow's 90 minutes on x86-64.
# Usage: ./run.sh    Settings: PARTS (the folder's parts), STRESS_RUNS (per mode, build and program, default 15; 30
# in ccsus-stress), and those of common/lib.sh, common/examples.sh (EX_*) and common/regsuite.sh (REG_*).
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
NAME=$(basename "$HERE")
case $NAME in
  ccsus-suite) DEF_PARTS="examples suite suitedbg stress" ;;
  ccsus-ex-suite) DEF_PARTS="examples suite" ;;
  ccsus-suitedbg) DEF_PARTS="suitedbg" ;;
  ccsus-stress) DEF_PARTS="stress" ;;
  *) echo "run.sh: unknown folder $NAME" >&2; exit 2 ;;
esac
PARTS=${PARTS:-$DEF_PARTS}
for p in $PARTS; do case $p in examples|suite|suitedbg|stress) ;; *) ev_say "unknown part $p (examples, suite, suitedbg, stress)"; exit 2 ;; esac; done
part() { case " $PARTS " in *" $1 "*) return 0 ;; esac; return 1; }
if [ "$NAME" = ccsus-stress ]; then STRESS_RUNS=${STRESS_RUNS:-30}; else STRESS_RUNS=${STRESS_RUNS:-15}; fi
build_of() { case $1 in main) echo up-5a90 ;; fix) echo ccs ;; esac; }

case $NAME in
  ccsus-suite) what="examples, regression suite and a stress test" ;;
  ccsus-ex-suite) what="examples and regression suite" ;;
  ccsus-suitedbg) what="regression suite on the debug runtime" ;;
  ccsus-stress) what="a stress test" ;;
esac
ev_init "$NAME" "No suspect mark for a CC chain's pointer (fork PR 82): $what against main"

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
  for s in main fix; do
    for p in ccsus ccsusn; do ev_compile "$(ev_mpl "$(build_of $s)")" "$p.$s" "$HERE/src/$p.mlb" || exit 1; done
  done
  rowname() { case $1 in ccsus) echo "ccsus (refs possibly at depth 0), $2" ;; ccsusn) echo "ccsusn (rounds inside a par), $2" ;; esac; }
  for i in $(seq 1 "$STRESS_RUNS"); do
    for mode in early late; do for p in ccsus ccsusn; do for s in main fix; do
      row=$(rowname $p $s)
      n=$(awk -F'\t' -v r="$row" '$1 == r' "$EV_O/runs.tsv" | grep -c . || true); n=$((n + 1))
      out=$EV_O/runs/$(echo "$row" | tr -c 'A-Za-z0-9._\n-' '_').$n.txt
      EV_TLIMIT=300 ev_run "$row" '^rounds [0-9]+ exercised [1-9][0-9]* wrong 0$' "$EV_O/bin/$p.$s" @mpl procs 4 -- $mode 20000 4000000 10
      c=$(grep -a -m1 '^ccs ' "$out" 2>/dev/null)
      e=$(sed -nE 's/^rounds [0-9]+ exercised ([0-9]+) wrong ([0-9]+)$/\1 \2/p' "$out" 2>/dev/null)
      printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$p" "$s" "$mode" "$i" "$EV_RES" "${e:--}" "${c:--}" >> "$EV_O/stress-counts.tsv"
    done; done; done; done
  for p in ccsus ccsusn; do for s in main fix; do ev_row "$(rowname $p $s)" "right in every run"; done; done
  med() { awk -F'\t' -v s="$1" '$2 == s && $7 != "-" { split($7, a, " "); print a[4] }' "$EV_O/stress-counts.tsv" | sort -n \
    | awk '{ v[NR] = $1 } END { if (NR == 0) print "-"; else print v[int((NR + 1) / 2)] }'; }
  mm=$(med main); mf=$(med fix)
  verdict=""
  if [ "$mm" != "-" ] && [ "$mf" != "-" ]; then
    if [ "$mf" -lt "$mm" ]; then verdict="fewer with the fix"; elif [ "$mf" = "$mm" ]; then verdict="the same"; else verdict="more with the fix"; fi
  fi
  ev_row_text "suspects marked per run (median), main / fix" "$mm / $mf${verdict:+: $verdict}" "fewer with the fix"
  ent() { awk -F'\t' -v s="$1" '$2 == s && $7 != "-" { split($7, a, " "); print a[6] }' "$EV_O/stress-counts.tsv" | sort -n \
    | awk '{ v[NR] = $1 } END { if (NR == 0) print "-"; else print v[int((NR + 1) / 2)] }'; }
  ev_row_text "entanglements per run (median), main / fix" "$(ent main) / $(ent fix)" "-"
  ex=$(awk -F'\t' '$6 != "-" { split($6, a, " "); if (a[1] < 10) n++ } END { print n + 0 }' "$EV_O/stress-counts.tsv")
  ev_row_text "stress runs with fewer than 10 of 10 rounds exercised" "$ex of $(grep -c . "$EV_O/stress-counts.tsv")" "-"
  cp "$EV_O/stress-counts.tsv" "$EV_O/runs/"
  ev_note "stress: ccsus and ccsusn, release, procs 4, MODE 20000 4000000 10 (N cells, STEPS stores, ROUNDS), modes early and late, $STRESS_RUNS runs per mode, program and build, interleaved; each run's counts (exercised, wrong, ccs, suspects_marked, entanglements, local_gcs) in out/runs/stress-counts.tsv."
fi

ev_note "Builds (TEMPORARY, branch tmp-ccsus): main = upstream 5a90702f0 (up-5a90); the fix = fix-cc-chain-suspect 7a1d6f4f5 (ccs, fork PR 82), on 5a90702f0."
ev_finish
