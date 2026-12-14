#!/usr/bin/env bash
# tests/lh-race/run.sh (2026-12-13): compiles src/lhrace.sml with the two probe builds and runs it with the probe
# on (MPL_LH_RACE=1). NOTE.md here has what it tests and the expected results.
#
# Builds (compilers; set the variables to point elsewhere, e.g. on CI):
#   plain  MPL_PLAIN  branch probe-lh-race (the probe on bb9f43dbe: plain store)
#          default ~/Claude/mpl-gc/variants/lhrace-plain-fe9104409/build/bin/mpl
#   cas    MPL_CAS    a0504130c (PR 71's head: CAS from start) + the probe commit
#          default ~/Claude/mpl-gc/variants/lhrace-cas-fe9104409/build/bin/mpl
# Each with the release runtime (rel) and -debug-runtime true (dbg).
# Rows "BUILD:RT:MODE:COUNT" ($ROWS); MODE race or uaf (src/lhrace.sml's header); uaf takes $N (300).
# Runtime settings, every run: @mpl procs 2 max-cc-depth 0 min-collection-size 1G (no CC, no policy-driven local
# collection: only the program's two forced ones, so nothing else moves the chunk's levelHead).
# Each run: time limit $TLIM s (default 120; then killed: HUNG). MPL programs run one at a time; on the owner's
# Mac also under repro/out/.lock (used when ~/Claude/mpl-gc/repro/lock.sh exists).
# Outcome per run (column "outcome"): STALE / OK (the probe's RESULT line), NOWINDOW (no RESULT line: the window was
# not reached; see the "lh-race: ... timed out" lines), then the end state: end / assert:FILE:LINE / SIGxxx / exitN /
# HUNG; "freed" is the probe's FREED line (DANGLING, ok, or - if the node wasn't freed during the run); "checks" is
# A's and B's check of o.
# Verdict: plain rows FAIL as expected (STALE; dbg also asserts at hierarchical-heap-collection.c:799-800), cas rows
# PASS (OK, end, both checks ok, no timeouts). The script exits 0 when every row matches that, 1 otherwise.
# Outputs: out/runs.tsv (one line per run), out/runs/TAG.txt (each run's output), out/compile.BUILD.RT.log.
# Usage: ./run.sh            compile and run the default rows
#        PARTS=run ./run.sh  run only (binaries already in out/bin)
# On the owner's Mac it goes through the machine's queue as one job, e.g.
#   heavy-run --light --cores 2 --est "0 h 10 min +/- 0 h 10 min" mpl-gc/lh-race ~/Claude/mpl-gc/tests/lh-race/run.sh
set -u
T=$(cd "$(dirname "$0")" && pwd); G=$HOME/Claude/mpl-gc
O=$T/${OUT:-out}; B=$O/bin; RD=$O/runs; mkdir -p "$B" "$RD"
TSV=$O/runs.tsv
MPL_PLAIN=${MPL_PLAIN:-$G/variants/lhrace-plain-fe9104409/build/bin/mpl}
MPL_CAS=${MPL_CAS:-$G/variants/lhrace-cas-fe9104409/build/bin/mpl}
TLIM=${TLIM:-120}; N=${N:-300}; PARTS=${PARTS:-compile run}
ROWS=${ROWS:-plain:rel:race:3 plain:dbg:race:3 cas:rel:race:3 cas:dbg:race:3 plain:rel:uaf:2 cas:rel:uaf:2 cas:dbg:uaf:1}
RTARGS=(@mpl procs 2 max-cc-depth 0 min-collection-size 1G --)
HDR="build rt mode i outcome end freed checks timeouts secs tag"

compile() {  # compile BUILD RT
  local b=$1 rt=$2 m f=()
  case $b in plain) m=$MPL_PLAIN;; cas) m=$MPL_CAS;; *) echo "unknown build $b"; exit 2;; esac
  [ "$rt" = dbg ] && f=(-debug-runtime true)
  (cd "$T/src" && "$m" "${f[@]}" -output "$B/lhrace.$b.$rt" lhrace.mlb) > "$O/compile.$b.$rt.log" 2>&1 \
    || { echo "COMPILE FAILED: $b $rt (out/compile.$b.$rt.log)"; exit 2; }
}

signame() { case $1 in 4) echo SIGILL;; 6) echo SIGABRT;; 7|10) echo SIGBUS;; 8) echo SIGFPE;; 9) echo SIGKILL;; 11) echo SIGSEGV;; *) echo SIG$1;; esac; }

LOCKED=
if [ -f "$G/repro/lock.sh" ]; then . "$G/repro/lock.sh"; LOCKED=1; fi

fails=0
one() {  # one BUILD RT MODE I
  local b=$1 rt=$2 m=$3 i=$4 tag="$1.$2.$3.$4" f st="" rc res endst freed checks to secs t0
  f=$RD/$tag.txt
  t0=$(date +%s)
  MPL_LH_RACE=1 "$B/lhrace.$b.$rt" "${RTARGS[@]}" $m $N > "$f" 2>&1 < /dev/null &
  local pid=$!
  [ -n "$LOCKED" ] && lock_add_pid $pid
  while kill -0 $pid 2>/dev/null; do
    sleep 0.2
    if [ $(( $(date +%s) - t0 )) -ge "$TLIM" ]; then kill -9 $pid; st=HUNG; break; fi
  done
  wait $pid; rc=$?
  secs=$(( $(date +%s) - t0 ))
  if grep -a -q 'lh-race: RESULT STALE' "$f"; then res=STALE
  elif grep -a -q 'lh-race: RESULT OK' "$f"; then res=OK
  else res=NOWINDOW; fi
  if [ -n "$st" ]; then endst=$st
  elif grep -a -q -E 'Assertion .*failed|Assertion failed' "$f"; then
    endst="assert:$(grep -a -m1 -E 'Assertion' "$f" | grep -a -o -E '[A-Za-z_./-]+\.c(:|, line )[0-9]+' | head -1 | sed 's/, line /:/')"
    [ "$endst" = "assert:" ] && endst=assert
  elif [ $rc -gt 128 ]; then endst=$(signame $((rc-128)))
  elif [ $rc -ne 0 ]; then endst=exit$rc
  elif grep -a -q '^end$' "$f"; then endst=end
  else endst=noend; fi
  freed=$(grep -a -m1 'lh-race: FREED' "$f" | awk '{print $NF}'); freed=${freed:--}
  checks="A:$(grep -a -m1 '^check A:' "$f" | awk '{print $3}') B:$(grep -a -m1 '^check B:' "$f" | awk '{print $3}')"
  to=$(grep -a -c '^timeout' "$f")
  local verdict=MISMATCH
  if [ $b = plain ] && [ $res = STALE ]; then
    if [ $rt = rel ] || [ "${endst#assert:*hierarchical-heap-collection.c:}" != "$endst" ]; then verdict=FAIL-as-expected; fi
  elif [ $b = cas ] && [ $res = OK ] && [ $endst = end ] && [ "$checks" = "A:ok B:ok" ] && [ $to = 0 ]; then
    verdict=PASS-as-expected
  fi
  [ $verdict = MISMATCH ] && fails=$((fails+1))
  [ -f "$TSV" ] || echo "$HDR" | tr ' ' '\t' > "$TSV"
  [ -f "$TSV" ] && { awk -F'\t' -v t=$tag '$NF != t' "$TSV" > "$TSV.tmp"; mv "$TSV.tmp" "$TSV"; }
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' $b $rt $m $i $res "$endst" "$freed" "$checks" $to $secs $tag >> "$TSV"
  printf '%-5s %-3s %-4s #%s  %-8s %-44s freed %-8s %-10s timeouts %s  %3ss  %s\n' \
    $b $rt $m $i $res "$endst" "$freed" "$checks" $to $secs $verdict
}

echo "== $(date '+%Y-%m-%d %H:%M') parts: $PARTS; rows: $ROWS; N $N; time limit $TLIM s"
case " $PARTS " in *" compile "*)
  done_b=" "
  for r in $ROWS; do
    IFS=: read -r b rt m c <<< "$r"
    case "$done_b" in *" $b.$rt "*) ;; *) compile $b $rt; done_b="$done_b$b.$rt ";; esac
  done
  echo "compiled:$done_b";;
esac
case " $PARTS " in *" run "*)
  if [ -n "$LOCKED" ]; then lock_take "$G/repro/out/.lock" wait || exit 99; lock_traps; trap 'lock_release' EXIT; fi
  for r in $ROWS; do
    IFS=: read -r b rt m c <<< "$r"
    for i in $(seq 1 "$c"); do one $b $rt $m $i; done
  done
  echo "== done $(date '+%H:%M'); $TSV; rows not as expected: $fails"
  [ $fails = 0 ] || exit 1;;
esac
