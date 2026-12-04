#!/bin/sh
# usage: run.sh   (from any directory); prints one block per check
# check.py is the published ../../parclear-route/check.py with check-walk.diff applied; made here if missing.
cd "$(dirname "$0")" || exit 1
if [ ! -f check.py ]; then
  cp ../../parclear-route/check.py check.py && patch -s check.py check-walk.diff || { rm -f check.py; exit 1; }
fi
for pv in "solo route-early" "solo-none route-early" "solo-walk route-early" "solo-walk route" "e-walk route-early" "e-walk route"; do
  set -- $pv
  python3 -I check.py --preset "$1" --variant "$2" > "out.$1.$2.txt" 2>&1
  head -1 "out.$1.$2.txt"; grep -E '^-- FAILS|every property holds' "out.$1.$2.txt" | sed 's/^/    /'
done
