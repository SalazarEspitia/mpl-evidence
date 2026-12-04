#!/bin/sh
# usage: run.sh   (from this directory); prints one block per check
cd "$(dirname "$0")" || exit 1
for pv in "solo route-early" "solo-none route-early" "solo-walk route-early" "solo-walk route" "e-walk route-early" "e-walk route"; do
  set -- $pv
  python3 -I check.py --preset "$1" --variant "$2" > "out.$1.$2.txt" 2>&1
  head -1 "out.$1.$2.txt"; grep -E '^-- FAILS|every property holds' "out.$1.$2.txt" | sed 's/^/    /'
done
