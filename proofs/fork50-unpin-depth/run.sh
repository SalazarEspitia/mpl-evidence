#!/bin/zsh
# The model checker's runs for README.md: the named runs, then the searches.
#   ./run.sh [LIMIT]        LIMIT: the state limit of each search (default 1000000)
# Writes out/round1.txt (the recorded copy is results/round1.txt).  One process, one core, a few GB at the default limit.
cd "${0:A:h}" || exit 1
limit=${1:-1000000}
mkdir -p out; out=out/round1.txt
{
  echo "# ptrcheck.py, $(date '+%Y-%m-%d %H:%M %Z'), state limit $limit"
  python3 ptrcheck.py all
  for name in i270 hole1 hole2 fix1-dst; do
    echo
    echo "== the run $name, with the PR's cap and no other fix =="
    python3 ptrcheck.py replay $name --cap pr
  done
  echo
  echo "== the run i270 on main =="
  python3 ptrcheck.py replay i270 --cap none
  echo
  echo "== the run fix1-dst with fix 1 without the destination's cap =="
  python3 ptrcheck.py replay fix1-dst --cap pr --fix1 nodst --fix2 on

  # cap fix1 fix2
  modes=(
    "none off off"
    "thr off off"
    "pr off off"
    "pr on off"
    "pr off on"
    "pr on on"
    "pr nodst on"
    "pr-notlast on on"
    "none on on"
  )
  scopes=(
    "--len 2 --objs 3 --thr 3"
    "--len 2 --objs 3 --thr 3 --steal-order"
    "--len 3 --objs 3 --thr 3"
  )
  for sc in "${scopes[@]}"; do
    echo
    echo "== searches, scope: $sc =="
    for m in "${modes[@]}"; do
      a=(${=m})
      python3 ptrcheck.py search --cap $a[1] --fix1 $a[2] --fix2 $a[3] ${=sc} --max-states $limit
    done
  done
  echo
  echo "# done $(date '+%Y-%m-%d %H:%M %Z')"
} 2>&1 | tee $out
