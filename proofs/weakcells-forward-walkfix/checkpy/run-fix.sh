#!/bin/sh
# usage: run-fix.sh   (from this directory); one block per preset, variant and change
# (FIX-NOTES.md: --fix none | a | b1 | b2).  On the owner's Mac it is submitted as one job:
# heavy-run --light --cores 1 --est "..." walkfix/checkpy ./run-fix.sh
cd "$(dirname "$0")" || exit 1
for pv in "solo-walk route-early" "solo-walk route" "e-walk route-early" "e-walk route" \
          "solo route-early" "solo route" "solo-none route-early" "window route" "window route-early"; do
  set -- $pv
  for fx in none a b1 b2; do
    python3 -I check.py --preset "$1" --variant "$2" --fix "$fx" > "out.$1.$2.$fx.txt" 2>&1
    head -1 "out.$1.$2.$fx.txt"; grep -E '^-- FAILS|every property holds' "out.$1.$2.$fx.txt" | sed 's/^/    /'
  done
done
