#!/bin/zsh
# Prints one line per GenMC log in out/ (MODEL-NAME.out.txt), in run.sh's configuration order: model, name,
# expectation, result, complete executions, GenMC's wall time, and for an error the events GenMC names with
# their source lines (and the assertion). A "Warning: Unordered writes!" line is noted: GenMC v0.20.0 warns
# when two writes to one location are not ordered by happens-before (here: a free and a reader's write, both
# relaxed); it is a warning on a graph met during exploration, not a failed check.
#   zsh summarize.sh > results.txt
set -u
cd "${0:A:h}"
names=(${(f)"$(sed -n 's/^"\([a-z0-9-]*\)|.*/\1/p' run.sh)"})
for name in "${names[@]}"; do
  for m in rc11 tso arm8; do
    log=out/$m-$name.out.txt
    [[ -f $log ]] || continue
    expect=$(sed -n "s/^\"$name|\\([a-z?]*\\)|.*/\\1/p" run.sh)
    execs=$(sed -n 's/^Number of complete executions explored: \([0-9]*\).*/\1/p' "$log" | tail -1)
    secs=$(sed -n 's/^Total wall-clock time: //p' "$log" | tail -1)
    err=$(grep -m1 -E '^Error: ' "$log" | sed 's/^Error: //')
    warn=$(grep -q '^Warning: Unordered writes' "$log" && print "(warning: unordered writes)")
    rc=$(sed -n 's/^# exit //p' "$log" | tail -1)
    where=
    if [[ -n $err ]]; then
      line=$(grep -A1 -m1 -E '^Error: ' "$log" | grep -E '^Event \(')
      for ev in ${(f)"$(print -r -- "$line" | grep -oE '\([0-9]+, [0-9]+\)')"}; do
        where+=" $ev$(grep -m1 -F "	$ev: " "$log" | grep -oE '[a-z0-9.-]+\.c:[0-9]+' | sed 's/^/ /')"
      done
      am=$(grep -m1 '^Assertion violation' "$log" | sed 's/^Assertion violation: //')
      [[ -n $am ]] && where+=" assert($am)"
      res=ERROR
    elif [[ $rc == 124 ]]; then
      res=TIMEOUT
    elif [[ $rc == 0 ]]; then
      res=no-error
    else
      res="FAILED(rc=$rc)"
    fi
    printf '%-5s %-30s expect=%-3s %-8s execs=%-8s %8s %s%s %s\n' "$m" "$name" "$expect" "$res" \
      "${execs:-?}" "${secs:-?}" "${err:-}" "$where" "${warn:-}"
  done
done
