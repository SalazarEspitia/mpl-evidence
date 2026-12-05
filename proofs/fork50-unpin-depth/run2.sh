#!/bin/zsh
# Round 2 of the model checker's runs (after round 1, run.sh, found hole 3): fix 3 as a switch, and the searches
# that look for issue 270's depth on main in a smaller scope.
#   ./run2.sh        writes out/round2.txt (the recorded copy is results/round2.txt).  One process, one core, a few GB.
cd "${0:A:h}" || exit 1
mkdir -p out; out=out/round2.txt
s() { python3 ptrcheck.py search "$@" }
{
  echo "# ptrcheck.py round 2, $(date '+%Y-%m-%d %H:%M %Z')"
  python3 ptrcheck.py all
  echo
  echo "== the run hole3, with the PR's cap and fixes 1 and 2 =="
  python3 ptrcheck.py replay hole3 --cap pr --fix1 on --fix2 on
  echo
  echo "== the run hole3-root on main =="
  python3 ptrcheck.py replay hole3-root --cap none
  echo
  echo "== the run hole3-root with the PR's cap =="
  python3 ptrcheck.py replay hole3-root --cap pr

  echo
  echo "== issue 270's depth: scope --len 2 --objs 3 --thr 2 =="
  for c in none thr pr; do
    s --cap $c --len 2 --objs 3 --thr 2 --max-states 3000000
  done
  s --cap none --fix1 on --fix2 on --fix3 cap --len 2 --objs 3 --thr 2 --max-states 3000000

  echo
  echo "== fix 3 with the PR's cap and fixes 1 and 2 =="
  for f3 in cap skip clear; do
    s --cap pr --fix1 on --fix2 on --fix3 $f3 --len 2 --objs 3 --thr 3 --max-states 3000000
    s --cap pr --fix1 on --fix2 on --fix3 $f3 --len 2 --objs 3 --thr 3 --steal-order --max-states 1000000
    s --cap pr --fix1 on --fix2 on --fix3 $f3 --len 3 --objs 3 --thr 3 --max-states 1000000
    s --cap pr --fix1 on --fix2 on --fix3 $f3 --len 2 --objs 4 --thr 3 --max-states 1000000
  done

  echo
  echo "== fix 3 without fix 1, without fix 2, without both =="
  s --cap pr --fix1 off --fix2 on --fix3 cap --len 2 --objs 3 --thr 3 --max-states 1000000
  s --cap pr --fix1 on --fix2 off --fix3 cap --len 2 --objs 3 --thr 3 --max-states 3000000
  s --cap pr --fix1 off --fix2 off --fix3 cap --len 2 --objs 3 --thr 3 --max-states 1000000
  echo
  echo "# done $(date '+%Y-%m-%d %H:%M %Z')"
} 2>&1 | tee $out
