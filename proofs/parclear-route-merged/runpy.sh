#!/usr/bin/env bash
# check.py over presets x variants: one output file per pair in out/py/ (with the traces),
# and a table, one block per pair, in results/py-table.txt.
#   ./runpy.sh                               every preset x every variant
#   ./runpy.sh "window drift" "main route"   some of them (the table then holds only those)
# CAP=N stops a check at N states (default 8000000; no published check comes near it).
set -u
cd "$(dirname "$0")"
mkdir -p out/py results
presets=${1:-"window drift drift2 pinned mixed ccd ccj nest solo"}
variants=${2:-"base main route route-nokeep route-setafter route-early route-exn route-exnh route-exnr route-noG route-nostop"}
cap=${CAP:-8000000}
for p in $presets; do
  for v in $variants; do
    f=out/py/$p.$v.txt
    python3 -I check.py --preset "$p" --variant "$v" --cap "$cap" > "$f" 2>&1
    head -1 "$f"
    grep '^-- FAILS' "$f" | sed 's/^/    /'
    grep -q 'every property holds' "$f" && echo "    every property holds"
  done
done | tee results/py-table.txt
echo "ran $(grep -c '^== preset' results/py-table.txt) checks" >> results/py-table.txt
