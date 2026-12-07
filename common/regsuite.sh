#!/usr/bin/env bash
# MPL's regression suite (regression/, MLton's tests) at one build, test by test, and the comparison of two runs.
#
# Usage:
#   common/regsuite.sh run BUILD OUTDIR       run the suite; OUTDIR/results.txt, results.tsv, info.txt
#   common/regsuite.sh compare DIR_A DIR_B    compare two runs test by test (exit 0 the same, 3 different)
#   common/regsuite.sh pair BUILD_A BUILD_B OUTDIR   both runs (OUTDIR/A-NAME, OUTDIR/B-NAME), then compare
# BUILD is a name of common/refs.sh (built if missing, or $MPL_<NAME>), or the path of a compiler (bin/mpl).
#
# It follows upstream's bin/regression: each top-level regression/NAME.sml is compiled with the same .mlb
# (basis, mlton and sml-nj, with its annotations) and the same per-test flags (exn-history*, gc-collect2, world*),
# run from its own folder with stdout and stderr together, "Nonzero exit status." added on a failure, and
# compared with NAME.ok, or the most specific NAME.{OBJPTR_REP,OBJPTR_REP}a{ALIGN},TARGET_OS,TARGET_ARCH,
# TARGET_ARCH-TARGET_OS}.ok when NAME.ok exists (the target's values come from `mpl -show path-map`). Skipped as
# upstream skips them: serialize, and world* on macOS. Differences from upstream: each compile and run has a time
# limit and a memory cap, the runs take the lock one at a time (lib.sh), and upstream's "-type-check true" is
# not passed unless REG_FLAGS says so (the owner's earlier suite runs didn't pass it either).
#
# results.txt, one line per test (the format of the owner's earlier runs):
#   NAME PASS | NAME DIFF STATUS | NAME COMPILE-FAIL | NAME RAN(no .ok) STATUS | NAME BUILT(nonterm) | NAME SKIP(why)
# where STATUS is exit0, exitN, signal-SIGSEGV, hung or memory. results.tsv adds times and peak memory. A test's
# files stay in OUTDIR/NAME/ when it doesn't pass (REG_KEEP=all keeps every test's).
#
# Settings: REG_TESTS (only these tests, space-separated), REG_SRC (the regression/ folder; default the build's
# src/regression, or the source tree beside a compiler at NAME/build/bin/mpl), REG_FLAGS (more compiler flags),
# REG_TLIMIT (s per run, 60), REG_CTLIMIT (s per compile, 300), REG_MEM_MB (cap per run, 4000), REG_CMEM_MB (cap
# per compile, 8000), REG_KEEP (failed or all), and lib.sh's (EV_LOCK, EV_BUILDS).
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/lib.sh"
ev_traps

usage() { sed -n '4,7p' "$0" | sed 's/^# //' >&2; exit 2; }

# reg_build BUILD: set RB_MPL (compiler), RB_NAME (a label), RB_TREE, RB_SRCDEF (its regression/ folder, if known)
reg_build() {
  local b=$1 d
  RB_SRCDEF=""
  if [ -x "$b" ] && [ ! -d "$b" ]; then
    RB_MPL=$(cd "$(dirname "$b")" && pwd)/$(basename "$b"); RB_NAME=$(basename "$(cd "$(dirname "$b")/../.." && pwd)")
  else
    RB_MPL=$(EV_O="" ev_mpl "$b") || exit 1; RB_NAME=$b
  fi
  d=$(cd "$(dirname "$RB_MPL")/.." && pwd)
  if [ -d "$d/src/regression" ]; then RB_SRCDEF=$d/src/regression
  elif [ -d "$d/../regression" ]; then RB_SRCDEF=$(cd "$d/../regression" && pwd); fi
  RB_TREE=$(ev_mpl_tree "$RB_MPL")
}

reg_run() {
  local build=$1 out=$2 src f sml x t d compare status extra arch os rep align n0
  reg_build "$build"
  src=${REG_SRC:-$RB_SRCDEF}
  [ -n "$src" ] && [ -d "$src" ] || { ev_say "regsuite: no regression/ folder for $build; set REG_SRC"; exit 2; }
  mkdir -p "$out"; out=$(cd "$out" && pwd)
  : > "$out/results.txt"
  printf 'test\tresult\tstatus\tcompile_ms\trun_ms\tpeak_mb\tpeak_src\n' > "$out/results.tsv"
  arch=$("$RB_MPL" -show path-map | sed -n 's/^TARGET_ARCH //p')
  os=$("$RB_MPL" -show path-map | sed -n 's/^TARGET_OS //p')
  rep=$("$RB_MPL" -show path-map | sed -n 's/^OBJPTR_REP //p')
  # shellcheck disable=SC2086
  align=$(echo "${REG_FLAGS:-}" | sed -n 's/.*-align \(.\).*/\1/p')
  [ -n "$align" ] || align=$("$RB_MPL" -z 2>&1 | sed -n 's/.*-align {\(.\).*/\1/p')
  {
    echo "build: $RB_NAME"
    echo "compiler: $RB_MPL"
    echo "tree: ${RB_TREE:-not known}"
    echo "suite: $src"
    echo "target: $arch-$os, $rep, align $align; .ok files tried: $rep ${rep}a$align $os $arch $arch-$os"
    echo "flags: ${REG_FLAGS:-none}; limits: compile ${REG_CTLIMIT:-300} s, run ${REG_TLIMIT:-60} s and ${REG_MEM_MB:-4000} MB"
    echo "platform: $(ev_plat) ($(uname -srm)), $(date -u '+%Y-%m-%d %H:%M UTC')"
    [ -n "${REG_TESTS:-}" ] && echo "only: $REG_TESTS"
  } > "$out/info.txt"
  ev_say "== regsuite: $RB_NAME ($RB_MPL), suite $src, into $out"
  n0=$(date +%s)
  for sml in "$src"/*.sml; do
    f=$(basename "$sml" .sml)
    if [ -n "${REG_TESTS:-}" ]; then case " $REG_TESTS " in *" $f "*) ;; *) continue ;; esac; fi
    case "$f" in
      serialize) echo "$f SKIP(upstream)" >> "$out/results.txt"; continue ;;
      world*) [ "$os" = darwin ] && { echo "$f SKIP(darwin)" >> "$out/results.txt"; continue; } ;;
    esac
    extra=()
    case "$f" in
      exn-history*) extra=(-const "Exn.keepHistory true") ;;
      gc-collect2) extra=(-runtime "mark-compact-ratio 1.001 copy-ratio 1.001 live-ratio 1.001") ;;
      world*) extra=(-link-opt -no-pie) ;;
    esac
    d=$out/$f; rm -rf "$d"; mkdir -p "$d"
    cp "$sml" "$d/"
    for x in "$src/$f".*; do case "$x" in *.sml) ;; *) cp -R "$x" "$d/" ;; esac; done
    # array-copy-par forks: bin/regression gives it fork-join.mlb (fork PR 60, fix-seqcopy-barrier)
    extra_mlb=(); [ "$f" = array-copy-par ] && extra_mlb=('$(SML_LIB)/basis/fork-join.mlb')
    printf '%s\n' '$(SML_LIB)/basis/basis.mlb' '$(SML_LIB)/basis/mlton.mlb' '$(SML_LIB)/basis/sml-nj.mlb' \
      ${extra_mlb[@]+"${extra_mlb[@]}"} 'ann' \
      '  "allowFFI true" "allowOverload true" "allowExtendedTextConsts true"' \
      '  "nonexhaustiveBind ignore" "nonexhaustiveMatch ignore" "redundantBind ignore" "redundantMatch ignore"' \
      "in $f.sml" 'end' > "$d/$f.mlb"
    # shellcheck disable=SC2086
    EV_LOCKED=0 EV_CWD=$d EV_TLIMIT=${REG_CTLIMIT:-300} EV_MEM_MB=${REG_CMEM_MB:-8000} \
      ev_exec "$d/$f.compile.log" "$RB_MPL" ${REG_FLAGS:-} ${extra[@]+"${extra[@]}"} -output "$f" "$f.mlb"
    local cms=$EV_MS
    if [ "$EV_STATUS" != exit ] || [ "$EV_RC" != 0 ] || [ ! -x "$d/$f" ]; then
      echo "$f COMPILE-FAIL" >> "$out/results.txt"
      printf '%s\tCOMPILE-FAIL\t%s\t%s\t-\t-\t-\n' "$f" "$EV_STATUS$EV_RC" "$cms" >> "$out/results.tsv"
      continue
    fi
    if [ -r "$d/$f.nonterm" ]; then
      echo "$f BUILT(nonterm)" >> "$out/results.txt"; rm -rf "$d"
      printf '%s\tBUILT(nonterm)\t-\t%s\t-\t-\t-\n' "$f" "$cms" >> "$out/results.tsv"
      continue
    fi
    EV_CWD=$d EV_TLIMIT=${REG_TLIMIT:-60} EV_MEM_MB=${REG_MEM_MB:-4000} ev_exec "$d/$f.out" "./$f"
    case $EV_STATUS in
      exit) status=exit$EV_RC ;;
      signal) status=signal-$EV_SIG ;;
      *) status=$EV_STATUS ;;
    esac
    [ "$status" = exit0 ] || echo "Nonzero exit status." >> "$d/$f.out"
    compare=""
    if [ -r "$d/$f.ok" ]; then
      compare=$d/$f.ok
      for x in "$rep" "${rep}a$align" "$os" "$arch" "$arch-$os"; do [ -r "$d/$f.$x.ok" ] && compare=$d/$f.$x.ok; done
    fi
    if [ -z "$compare" ]; then t="RAN(no .ok) $status"
    elif diff -q "$compare" "$d/$f.out" >/dev/null; then t=PASS
    else t="DIFF $status"; diff "$compare" "$d/$f.out" | head -40 > "$d/$f.diff"; fi
    echo "$f $t" >> "$out/results.txt"
    printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$f" "${t%% *}" "$status" "$cms" "$EV_MS" "$EV_PEAK_MB" "$EV_PEAK_SRC" >> "$out/results.tsv"
    rm -f "$d/$f"
    if [ "$t" = PASS ] && [ "${REG_KEEP:-failed}" != all ]; then rm -rf "$d"; fi
  done
  reg_summary "$out" "$RB_NAME" "$(( $(date +%s) - n0 ))" | tee "$out/summary.txt"
}

reg_summary() {  # DIR LABEL [SECONDS]
  local r=$1/results.txt
  echo "$2: $(grep -c . "$r") tests: $(grep -c ' PASS$' "$r") pass, $(grep -c ' DIFF' "$r") diff, $(grep -c ' COMPILE-FAIL' "$r") compile-fail, $(grep -c ' RAN(no' "$r") ran without .ok, $(grep -c ' BUILT(nonterm)' "$r") nonterm built, $(grep -c ' SKIP' "$r") skipped${3:+, $3 s}"
  if grep -q -E ' DIFF| COMPILE-FAIL' "$r"; then
    echo "  not passing: $(grep -E ' DIFF| COMPILE-FAIL' "$r" | awk '{ print $1 }' | tr '\n' ' ')"
  fi
}

# compare DIR_A DIR_B: by test name and result (PASS, DIFF, ...); the status after a DIFF is left out, as in the
# owner's earlier comparisons
reg_compare() {
  local a=$1 b=$2 ta tb
  [ -r "$a/results.txt" ] && [ -r "$b/results.txt" ] || { ev_say "regsuite compare: no results.txt in $a or $b"; exit 2; }
  norm() { awk '{ print $1, $2 }' "$1/results.txt" | sort; }
  ta=$(mktemp); tb=$(mktemp)
  norm "$a" > "$ta"; norm "$b" > "$tb"
  if cmp -s "$ta" "$tb"; then
    echo "identical, test by test ($(grep -c . "$ta") tests): $a and $b"
    rm -f "$ta" "$tb"; return 0
  fi
  echo "differ, test by test: A = $a, B = $b"
  join -a1 -a2 -e '(none)' -o 0,1.2,2.2 "$ta" "$tb" | awk '$2 != $3 { printf "  %s: A %s, B %s\n", $1, $2, $3 }'
  rm -f "$ta" "$tb"
  return 3
}

cmd=${1:-}; shift || true
case $cmd in
  run) [ $# = 2 ] || usage; reg_run "$1" "$2" ;;
  compare) [ $# = 2 ] || usage; reg_compare "$1" "$2"; exit $? ;;
  pair)
    [ $# = 3 ] || usage
    mkdir -p "$3"
    na=$(basename "$1"); nb=$(basename "$2"); [ "$na" = mpl ] && na=a; [ "$nb" = mpl ] && nb=b
    reg_run "$1" "$3/A-$na"; reg_run "$2" "$3/B-$nb"
    reg_compare "$3/A-$na" "$3/B-$nb" | tee "$3/compare.txt"
    exit "${PIPESTATUS[0]}" ;;
  *) usage ;;
esac
