#!/usr/bin/env bash
# The runtime functions of issue 256 take the GC_state instead of looking it up (upstream PRs 263-266). A change of
# no behaviour, so the guard is that nothing changed: the span as merged, upstream main before the four merges
# (bd820dc40, "before") and after the last of them (73b576a61, "after"), and upstream main ("main"; the weekly
# watch puts upstream main's head there).
#   lock      test_parallel_lock.sml (the independent review's test): MLton.Parallel's processor numbers, the
#             Deprecated lock under contention (32 tasks x 2,000 increments), and parallel writes of new strings
#             into an older array; release, debug runtime and -detect-entanglement false, procs 1 and 4
#   examples  MPL's 13 examples (common/examples.sh), release and debug runtimes, procs 1 and 4, on each side, and
#             before against after run by run
#   suite     (not in the default) MLton's regression suite on before and after, compared test by test
#             (common/regsuite.sh pair); about 15-30 minutes a build
# Usage: ./run.sh    Settings: PARTS ("lock examples"; add "suite"), SIDES ("before after main"; "main" alone is
# the watch's), RUNS (2 per lock row), PROCS (4; 3 under 4 cores), MPL_UP_BD82, MPL_UP_73B5, MPL_MAIN (existing
# compilers), and those of common/lib.sh, common/examples.sh (EX_*) and common/regsuite.sh (REG_*).
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
PARTS=${PARTS:-lock examples}
for p in $PARTS; do case $p in lock|examples|suite) ;; *) ev_say "unknown part $p (lock, examples, suite)"; exit 2 ;; esac; done
part() { case " $PARTS " in *" $1 "*) return 0 ;; esac; return 1; }
side() { case " $SIDES " in *" $1 "*) return 0 ;; esac; return 1; }
SIDES=${SIDES:-before after main}
RUNS=${RUNS:-2}
if [ -z "${PROCS:-}" ]; then if [ "$(ev_cores)" -ge 4 ]; then PROCS=4; else PROCS=3; fi; fi
build_of() { case $1 in before) echo up-bd82 ;; after) echo up-73b5 ;; main) echo main ;; *) return 1 ;; esac; }
for s in $SIDES; do build_of "$s" >/dev/null || { ev_say "unknown side $s (before, after, main)"; exit 2; }; done

ev_init pass-gcstate "The GC_state passed, not looked up (upstream PRs 263-266, issue 256): before and after the merges, and main"
if part lock; then
  for s in $SIDES; do
    M=$(ev_mpl "$(build_of "$s")") || exit 1
    ev_compile "$M" "lock.$s.opt" "$HERE/test_parallel_lock.mlb" -default-type int64 || exit 1
    ev_compile "$M" "lock.$s.dbg" "$HERE/test_parallel_lock.mlb" -default-type int64 -debug true -debug-runtime true || exit 1
    ev_compile "$M" "lock.$s.nodetect" "$HERE/test_parallel_lock.mlb" -default-type int64 -detect-entanglement false || exit 1
  done
  for s in $SIDES; do
    for fl in opt dbg nodetect; do
      for P in 1 "$PROCS"; do
        for i in $(seq 1 "$RUNS"); do
          ev_run "parallel lock, $s, $fl, procs $P" "^PASS: nprocs=$P counter=64000\$" "$EV_O/bin/lock.$s.$fl" @mpl procs "$P" --
        done
        ev_row "parallel lock, $s, $fl, procs $P" "right (macOS, on ddb5b5c08 and with the four merged: 3 of 3 at procs 1, 4 and 20)"
      done
    done
  done
  ev_note "lock: \`test_parallel_lock\` compiled three ways (opt: \`-default-type int64\`; dbg: plus \`-debug true -debug-runtime true\`; nodetect: plus \`-detect-entanglement false\`), $RUNS runs per row. Right: exit 0 and \`PASS: nprocs=P counter=64000\`."
fi
if part examples; then
  for s in $SIDES; do
    "$EV_ROOT/common/examples.sh" run "$(build_of "$s")" "$EV_O/examples-$s" > "$EV_O/examples-$s.log" 2>&1 \
      || ev_say "examples ($s): common/examples.sh ended with an error (see $EV_O/examples-$s.log)"
    if [ -r "$EV_O/examples-$s/results.tsv" ]; then
      awk -F'\t' -v row="examples, $s" 'NR > 1 { res = ($4 == "PASS") ? "right" : "crashed"; d = ($4 == "PASS") ? "" : $1 " procs " $2 " " $3 ": " $5
        printf "%s\t%s\t%s\t%s\t%s\t%s\n", row, res, $6, d, $7, 0 }' "$EV_O/examples-$s/results.tsv" >> "$EV_O/runs.tsv"
    fi
    ev_row "examples, $s" "13 of 13 pass in each flavour (release, debug) and processor count (1, 4): 52 runs"
  done
  if side before && side after; then
    cmpres=$("$EV_ROOT/common/examples.sh" compare "$EV_O/examples-before" "$EV_O/examples-after" 2>&1 | head -1)
    ev_row_text "examples, before against after, run by run" "$(echo "$cmpres" | sed -E 's/: .*//')" "identical"
  fi
  ev_note "examples: MPL's 13 examples with upstream's examples workflow's commands and outputs (common/examples.sh), flavours ${EX_FLAVOURS:-rel dbg}, procs ${EX_PROCS:-1 4}."
fi
if part suite; then
  if side before && side after; then
    "$EV_ROOT/common/regsuite.sh" pair up-bd82 up-73b5 "$EV_O/suite" > "$EV_O/suite.log" 2>&1; rc=$?
    case $rc in 0) t="identical, test by test" ;; 3) t="different: $(( $(grep -c . "$EV_O/suite/compare.txt" 2>/dev/null || echo 1) - 1 )) tests (suite/compare.txt)" ;; *) t="the suite didn't finish (exit $rc; suite.log)" ;; esac
    ev_row_text "regression suite, before against after" "$t" "identical (the four PRs' own checks: the suite the same as main's)"
    ev_note "suite: MLton's regression suite (common/regsuite.sh pair up-bd82 up-73b5${REG_FLAGS:+, flags $REG_FLAGS}${REG_TESTS:+, tests $REG_TESTS})."
  else ev_say "suite: needs SIDES with before and after; skipped"; fi
fi
ev_finish
