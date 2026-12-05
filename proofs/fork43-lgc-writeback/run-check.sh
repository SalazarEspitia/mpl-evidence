#!/bin/zsh
# The exhaustive checks: K=2 and K=3 without the ML compare-and-swap, K=2 with it, each searched depth-first
# (check-depth.py) and breadth-first (check-breadth.py: the same model; its runs are the shortest). Logs:
# out/check-{depth,breadth}-*.log (the recorded copies are results/check-{depth,breadth}-*.log).
# PYTHONHASHSEED=0 fixes Python's iteration order, so that a rerun prints the same example runs.
#   zsh run-check.sh
cd "${0:A:h}"
mkdir -p out
export PYTHONHASHSEED=0
rc=0
for search in depth breadth; do
  python3 check-$search.py 2 > out/check-$search-k2.log 2>&1 || rc=1
  python3 check-$search.py 2 cas > out/check-$search-k2-cas.log 2>&1 || rc=1
  python3 check-$search.py 3 > out/check-$search-k3.log 2>&1 || rc=1
done
tail -2 out/check-*.log
exit $rc
