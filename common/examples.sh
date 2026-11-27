#!/usr/bin/env bash
# MPL's 13 examples at one build, with the commands and expected outputs of upstream's examples workflow
# (.github/workflows/examples.yml: examples/expected/NAME.ok, timing stripped), and the comparison of two runs.
#
# Usage:
#   common/examples.sh run BUILD OUTDIR       compile and run; OUTDIR/results.txt, results.tsv, info.txt
#   common/examples.sh compare DIR_A DIR_B    compare two runs example by example (exit 0 the same, 3 different)
# BUILD is a name of common/refs.sh (built if missing, or $MPL_<NAME>), or the path of a compiler (bin/mpl).
#
# Each example is compiled with the examples Makefile's flags (-default-type int64 -default-type word64), in each
# flavour of EX_FLAVOURS (rel: those flags; dbg: plus -debug-runtime true), and run at each processor count of
# EX_PROCS with "@mpl procs P --" before upstream's arguments, one at a time under lib.sh's limits and lock.
# A run passes when it exits with 0 and its output, timing stripped, is the .ok file; ray, seam-carve and reverb
# also print their output file's MD5, as upstream's commands do.
#
# results.txt, one line per run: FLAVOUR PROCS NAME PASS|FAIL STATUS|COMPILE-FAIL; then one summary line per
# flavour and processor count. A failed run's output stays in OUTDIR/FLAVOUR/.
#
# Settings: EX_FLAVOURS ("rel dbg"), EX_PROCS ("1 4"), EX_ONLY (some example names), EX_SRC (an examples/ folder
# with expected/; default the build's src/examples, or the source tree beside a compiler at NAME/build/bin/mpl;
# older trees have no expected/, so name a newer tree's), EX_TLIMIT (s per run, 300), EX_MEM_MB (cap, 4000), and
# lib.sh's.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/lib.sh"
ev_traps

usage() { sed -n '5,7p' "$0" | sed 's/^# //' >&2; exit 2; }
EXAMPLES="fib random primes msort dmm ray nn nqueens coins tokens dedup seam-carve reverb"

ex_args() {  # the arguments upstream's workflow gives each example
  case $1 in
    fib) echo "-N 20" ;; random) echo "-N 1000 -seed 1" ;; primes) echo "-N 10000" ;; msort) echo "-N 20000" ;;
    dmm) echo "-N 16" ;; ray) echo "-m 32 -n 32 -s rgbbox -f ray_result.ppm" ;; nn) echo "-N 500" ;;
    nqueens) echo "-N 10" ;; coins) echo "-N 100 -repeat 1" ;; tokens|dedup) echo "expected/input.txt" ;;
    seam-carve) echo "ray_result.ppm -num-seams 5 -output seam_result.gif" ;;
    reverb) echo "expected/test.wav -output reverb_result.wav" ;;
  esac
}
ex_file() { case $1 in ray) echo ray_result.ppm ;; seam-carve) echo seam_result.gif ;; reverb) echo reverb_result.wav ;; esac; }
ex_md5() { { md5sum "$1" 2>/dev/null || md5 -r "$1"; } | cut -d' ' -f1; }
ex_strip() {
  sed -E -e 's/[Ff]inished in:? [0-9]+\.[0-9]+s\.?//g' -e 's/ in [0-9]+\.[0-9]+s\.?//g' -e 's/[[:space:]]+$//' | sed '/^$/d'
}

ex_run() {
  local build=$1 out=$2 mpl name src d fl p e flags status file got pass fails total line
  if [ -x "$build" ] && [ ! -d "$build" ]; then mpl=$(cd "$(dirname "$build")" && pwd)/$(basename "$build"); name=$(basename "$(cd "$(dirname "$build")/../.." && pwd)")
  else mpl=$(EV_O="" ev_mpl "$build") || exit 1; name=$build; fi
  d=$(cd "$(dirname "$mpl")/.." && pwd)
  src=${EX_SRC:-}
  if [ -z "$src" ]; then
    if [ -d "$d/src/examples" ]; then src=$d/src/examples; elif [ -d "$d/../examples" ]; then src=$(cd "$d/../examples" && pwd); fi
  fi
  [ -n "$src" ] && [ -d "$src/expected" ] || { ev_say "examples: no examples/ with expected/ for $build (${src:-none}); set EX_SRC"; exit 2; }
  mkdir -p "$out"; out=$(cd "$out" && pwd)
  : > "$out/results.txt"
  printf 'flavour\tprocs\texample\tresult\tstatus\tms\tpeak_mb\n' > "$out/results.tsv"
  {
    echo "build: $name"; echo "compiler: $mpl"; echo "tree: $(ev_mpl_tree "$mpl")"; echo "examples: $src"
    echo "flavours: ${EX_FLAVOURS:-rel dbg}; procs: ${EX_PROCS:-1 4}; limits ${EX_TLIMIT:-300} s and ${EX_MEM_MB:-4000} MB per run"
    echo "platform: $(ev_plat) ($(uname -srm)), $(date -u '+%Y-%m-%d %H:%M UTC')"
  } > "$out/info.txt"
  ev_say "== examples: $name ($mpl), into $out"
  for fl in ${EX_FLAVOURS:-rel dbg}; do
    case $fl in rel) flags=() ;; dbg) flags=(-debug-runtime true) ;; *) ev_say "examples: unknown flavour $fl"; exit 2 ;; esac
    e=$out/$fl; rm -rf "$e"; mkdir -p "$e"; cp -R "$src/expected" "$e/"
    for x in ${EX_ONLY:-$EXAMPLES}; do
      EV_LOCKED=0 EV_CWD=$src EV_TLIMIT=600 EV_MEM_MB=8000 \
        ev_exec "$e/$x.compile.log" "$mpl" -default-type int64 -default-type word64 ${flags[@]+"${flags[@]}"} -output "$e/$x" "src/$x/sources.mlb"
      [ "$EV_STATUS" = exit ] && [ "$EV_RC" = 0 ] && [ -x "$e/$x" ] || ev_say "  COMPILE FAILED: $x ($fl); see $e/$x.compile.log"
    done
    for p in ${EX_PROCS:-1 4}; do
      fails=0; total=0
      for x in ${EX_ONLY:-$EXAMPLES}; do
        total=$((total + 1))
        if [ ! -x "$e/$x" ]; then
          echo "$fl $p $x FAIL COMPILE-FAIL" >> "$out/results.txt"; fails=$((fails + 1)); continue
        fi
        # shellcheck disable=SC2046
        EV_CWD=$e EV_TLIMIT=${EX_TLIMIT:-300} EV_MEM_MB=${EX_MEM_MB:-4000} ev_exec "$e/$x.p$p.out" "./$x" @mpl procs "$p" -- $(ex_args "$x")
        case $EV_STATUS in exit) status=exit$EV_RC ;; signal) status=signal-$EV_SIG ;; *) status=$EV_STATUS ;; esac
        file=$(ex_file "$x")
        if [ -n "$file" ] && [ "$status" = exit0 ]; then echo "$file checksum: $(ex_md5 "$e/$file")" >> "$e/$x.p$p.out"; fi
        got=$(ex_strip < "$e/$x.p$p.out")
        if [ "$status" = exit0 ] && [ "$got" = "$(cat "$e/expected/$x.ok")" ]; then pass=PASS
        else pass=FAIL; fails=$((fails + 1)); echo "$got" | diff - "$e/expected/$x.ok" | head -20 > "$e/$x.p$p.diff"; fi
        echo "$fl $p $x $pass $status" >> "$out/results.txt"
        printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$fl" "$p" "$x" "$pass" "$status" "$EV_MS" "$EV_PEAK_MB" >> "$out/results.tsv"
        [ "$pass" = PASS ] && rm -f "$e/$x.p$p.out"
        ev_say "  $fl procs $p $x: $pass ($status, $EV_MS ms, $EV_PEAK_MB MB)"
      done
      line="examples, $fl, procs $p: $((total - fails)) of $total pass"
      echo "$line" >> "$out/summary.txt"; echo "$line"
    done
    for x in ${EX_ONLY:-$EXAMPLES}; do rm -f "$e/$x"; done
  done
}

ex_compare() {
  local a=$1 b=$2 ta tb
  [ -r "$a/results.txt" ] && [ -r "$b/results.txt" ] || { ev_say "examples compare: no results.txt in $a or $b"; exit 2; }
  ta=$(mktemp); tb=$(mktemp)
  awk '{ print $1 "/" $2 "/" $3, $4 }' "$a/results.txt" | sort > "$ta"
  awk '{ print $1 "/" $2 "/" $3, $4 }' "$b/results.txt" | sort > "$tb"
  if cmp -s "$ta" "$tb"; then echo "identical, run by run ($(grep -c . "$ta") runs): $a and $b"; rm -f "$ta" "$tb"; return 0; fi
  echo "differ, run by run: A = $a, B = $b"
  join -a1 -a2 -e '(none)' -o 0,1.2,2.2 "$ta" "$tb" | awk '$2 != $3 { printf "  %s: A %s, B %s\n", $1, $2, $3 }'
  rm -f "$ta" "$tb"; return 3
}

cmd=${1:-}; shift || true
case $cmd in
  run) [ $# = 2 ] || usage; rm -f "$2/summary.txt" 2>/dev/null; ex_run "$1" "$2" ;;
  compare) [ $# = 2 ] || usage; ex_compare "$1" "$2"; exit $? ;;
  *) usage ;;
esac
