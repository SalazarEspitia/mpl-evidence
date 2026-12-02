#!/usr/bin/env bash
# TLC over ParClearRoute.tla, one run per configuration in cfg/ (or the names given):
# TLC's output in out/tlc/, one line per configuration in results/tlc-table.txt.
#   ./runtlc.sh [NAME...]
# TLC="java -Xmx2g -cp /path/to/tla2tools.jar tlc2.TLC" picks the checker (default: a `tlc`
# command on PATH). -deadlock turns TLC's deadlock check off (check.py has its own).
set -u
cd "$(dirname "$0")"
here=$PWD
tlc=${TLC:-tlc}
mkdir -p out/tlc out/tlc-work results
if [ $# -gt 0 ]; then names="$*"; else names=$(cd cfg && ls *.cfg | sed 's/\.cfg$//'); fi
cd out/tlc-work
for n in $names; do
  $tlc -workers 2 -deadlock -metadir "./states-$n" -config "$here/cfg/$n.cfg" "$here/ParClearRoute.tla" > "../tlc/$n.txt" 2>&1
  echo "== $n: $(grep -E 'distinct states found|is violated|No error has been found' "../tlc/$n.txt" | tr '\n' ' ')"
done | tee "$here/results/tlc-table.txt"
