#!/usr/bin/env bash
# One line per preset x variant: states, and "holds" or the names of the properties that fail;
# then TLC's table and the Rocq check's last lines. Reads out/py/ (written by runpy.sh).
cd "$(dirname "$0")"
for f in out/py/*.txt; do
  n=$(basename "$f" .txt)
  st=$(head -1 "$f" | sed -E 's/.*: ([0-9]+) states.*(exhaustive|CAPPED).*/\1 \2/')
  fails=$(grep '^-- FAILS' "$f" | sed -E 's/^-- FAILS ([^ ]+) .*/\1/' | tr '\n' ' ')
  printf "%-28s %-22s %s\n" "$n" "$st" "${fails:-holds}"
done
echo
cat results/tlc-table.txt
echo
tail -2 results/rocq.txt
