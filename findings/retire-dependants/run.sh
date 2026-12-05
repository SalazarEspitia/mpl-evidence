#!/usr/bin/env bash
# HM_HH_freeAllDependants always retires (fork PR 18, issue 229). The PR removes a branch that frees a dependant
# heap record without retiring it; on upstream main both callers pass the constant TRUE, so the branch never runs
# and no program can fail on main (the README cites the lines). What can be run is that nothing changes:
#   deps      a program that makes and frees many union-find dependants (the owner's tests/i229-failing), on main
#             and the fix, release at procs 4 (R rounds 1, 4, 16) and 1, and the debug runtime at procs 1 and 4;
#             right: the expected sum
#   examples  MPL's 13 examples (common/examples.sh) on both builds, release and debug runtimes, procs 1 and 4,
#             and their comparison run by run
# Usage: ./run.sh    Settings: PARTS ("deps examples"), RUNS (2 per deps row), P4 (4; 3 under 4 cores),
# MPL_MAIN, MPL_RD (existing compilers), and those of common/lib.sh and common/examples.sh (EX_*).
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
PARTS=${PARTS:-deps examples}
part() { case " $PARTS " in *" $1 "*) return 0 ;; esac; return 1; }
RUNS=${RUNS:-2}
if [ -z "${P4:-}" ]; then if [ "$(ev_cores)" -ge 4 ]; then P4=4; else P4=3; fi; fi

ev_init retire-dependants "HM_HH_freeAllDependants always retires (issue 229): upstream main against fork PR 18"
MAIN=$(ev_mpl main) || exit 1
FIX=$(ev_mpl rd) || exit 1

if part deps; then
  for b in main fix; do
    m=$MAIN; [ $b = fix ] && m=$FIX
    ev_compile "$m" "deps.$b" "$HERE/deps.mlb" -default-type int64 -default-type word64 || exit 1
    ev_compile "$m" "deps.$b.dbg" "$HERE/deps.mlb" -default-type int64 -default-type word64 -debug-runtime true || exit 1
  done
  # sum of R rounds over N leaves: R * (8 * (0 + ... + (N-1)) + 28 * N)
  sum() { awk -v n="$1" -v r="$2" 'BEGIN { printf "%.0f", r * (8 * n * (n - 1) / 2 + 28 * n) }'; }
  CELLS="rel,$P4,200000,1 rel,$P4,200000,4 rel,$P4,200000,16 rel,1,200000,4 dbg,1,50000,2 dbg,$P4,50000,2"
  for c in $CELLS; do
    IFS=, read -r fl p n r <<< "$c"
    sfx=""; [ "$fl" = dbg ] && sfx=.dbg
    row="deps N=$n R=$r, $fl, procs $p"
    for i in $(seq 1 "$RUNS"); do
      for b in main fix; do ev_run "$row, $b" "^deps N=$n R=$r sum $(sum "$n" "$r")\$" "$EV_O/bin/deps.$b$sfx" @mpl procs "$p" -- "$n" "$r"; done
    done
    ev_row "$row, main" "right (macOS: every configuration)"
    ev_row "$row, fix" "right, the same sum as main"
  done
  ev_note "deps: \`deps N R\`, R rounds of a parallel sum over N leaves; each promoted par's heap becomes a dependant of its parent's, freed by the next collection of that heap (HM_HH_freeAllDependants). Compiled with \`-default-type int64 -default-type word64\`; \`dbg\` adds \`-debug-runtime true\`. $RUNS runs per row and build, alternating. Right: exit 0 and the expected sum."
fi

if part examples; then
  for b in main fix; do
    n=main; [ $b = fix ] && n=rd
    "$EV_ROOT/common/examples.sh" run "$n" "$EV_O/examples-$b" > "$EV_O/examples-$b.log" 2>&1 \
      || ev_say "examples ($b): common/examples.sh ended with an error (see $EV_O/examples-$b.log)"
    # one runs.tsv line per example run
    if [ -r "$EV_O/examples-$b/results.tsv" ]; then
      awk -F'\t' -v row="examples, $b" 'NR > 1 { res = ($4 == "PASS") ? "right" : "crashed"; d = ($4 == "PASS") ? "" : $1 " procs " $2 " " $3 ": " $5
        printf "%s\t%s\t%s\t%s\t%s\t%s\n", row, res, $6, d, $7, 0 }' "$EV_O/examples-$b/results.tsv" >> "$EV_O/runs.tsv"
    fi
    ev_row "examples, $b" "13 of 13 pass in each flavour (release, debug) and processor count (1, 4): 52 runs"
  done
  cmpres=$("$EV_ROOT/common/examples.sh" compare "$EV_O/examples-main" "$EV_O/examples-fix" 2>&1 | head -1)
  ev_row_text "examples, main against the fix, run by run" "$(echo "$cmpres" | sed -E 's/: .*//')" "identical"
  ev_note "examples: MPL's 13 examples with upstream's examples workflow's commands and outputs (common/examples.sh), flavours ${EX_FLAVOURS:-rel dbg}, procs ${EX_PROCS:-1 4}."
fi
ev_finish
