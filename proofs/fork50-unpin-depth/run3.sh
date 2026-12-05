#!/bin/zsh
# Round 3 of the model checker's runs (after round 2 found that fix 2 in its form "on" opens a hole): fix 2 in
# the form "clear" (the join's clear keeps an entry whose object is pinned, by either type, above the list's depth).
#   ./run3.sh        writes out/round3.txt (the recorded copy is results/round3.txt).  One process, one core, a few GB.
cd "${0:A:h}" || exit 1
mkdir -p out; out=out/round3.txt
s() { python3 ptrcheck.py search "$@" }
{
  echo "# ptrcheck.py round 3, $(date '+%Y-%m-%d %H:%M %Z')"
  python3 ptrcheck.py all
  echo
  echo "== the run fix2-hole, with the PR's cap and fix 2 in the form on =="
  python3 ptrcheck.py replay fix2-hole --cap pr --fix2 on
  echo
  echo "== the run fix2-hole, with the PR's cap and the code's pin rule =="
  python3 ptrcheck.py replay fix2-hole --cap pr
  echo
  echo "== the run hole2, with the PR's cap and fix 2 in the form clear =="
  python3 ptrcheck.py replay hole2 --cap pr --fix2 clear

  echo
  echo "== the PR's cap, fix 1, fix 2 (clear), fix 3 =="
  for f3 in cap skip clear; do
    s --cap pr --fix1 on --fix2 clear --fix3 $f3 --len 2 --objs 3 --thr 3 --max-states 3000000
    s --cap pr --fix1 on --fix2 clear --fix3 $f3 --len 2 --objs 3 --thr 3 --steal-order --max-states 1000000
    s --cap pr --fix1 on --fix2 clear --fix3 $f3 --len 3 --objs 3 --thr 3 --max-states 1000000
    s --cap pr --fix1 on --fix2 clear --fix3 $f3 --len 2 --objs 4 --thr 3 --max-states 1000000
  done
  echo
  echo "== main with fixes 1, 2 (clear) and 3, without the PR's cap =="
  s --cap none --fix1 on --fix2 clear --fix3 cap --len 2 --objs 3 --thr 3 --max-states 3000000
  echo
  echo "# done $(date '+%Y-%m-%d %H:%M %Z')"
} 2>&1 | tee $out
