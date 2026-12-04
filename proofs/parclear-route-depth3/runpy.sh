#!/usr/bin/env bash
# check.py over presets x variants: one output file per pair in out/py/ (with the traces),
# and a table, one block per pair, in results/py-table.txt.
#   ./runpy.sh                               every preset x every variant
#   ./runpy.sh "window drift" "main route"   some of them (the table then holds only those)
# CAP=N stops a check at N states (default 8000000; no published check comes near it).
# TABLE=FILE writes the table there instead of results/py-table.txt (the published 99 checks).
set -u
cd "$(dirname "$0")"
mkdir -p out/py results
presets=${1:-"window drift drift2 pinned mixed ccd ccj nest solo"}
variants=${2:-"base main route route-nokeep route-setafter route-early route-exn route-exnh route-exnr route-noG route-nostop"}
cap=${CAP:-8000000}
table=${TABLE:-results/py-table.txt}
for p in $presets; do
  for v in $variants; do
    f=out/py/$p.$v.txt
    python3 -I check.py --preset "$p" --variant "$v" --cap "$cap" > "$f" 2>&1
    head -1 "$f"
    grep -E '^-- (FAILS|NOTE|SEEN)' "$f" | sed 's/^/    /'
    grep -q 'every property holds' "$f" && echo "    every property holds"
  done
done | tee "$table"
echo "ran $(grep -c '^== preset' "$table") checks" >> "$table"
