#!/bin/sh
# usage: run.sh   (from any directory; needs python3, nothing else)
# The replay of the three runs on every column, then two exhaustive searches.
# Prints the same text as results.txt.
cd "$(dirname "$0")" || exit 1
echo "## replay"
python3 -I check.py replay || exit 1
echo
echo "## search: 3 objects, heaps to depth 2, 1 fork, 10 steps (all-keep, all-fixes)"
python3 -I check.py search 3 2 1 10 all-keep all-fixes || exit 1
echo
echo "## search: 4 objects, heaps to depth 2, 1 fork, 9 steps (all-fixes)"
python3 -I check.py search 4 2 1 9 all-fixes || exit 1
echo
echo "## search: 3 objects, heaps to depth 3, 2 forks, 9 steps (all-fixes)"
python3 -I check.py search 3 3 2 9 all-fixes || exit 1
