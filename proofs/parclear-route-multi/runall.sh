#!/usr/bin/env bash
# Everything, in order: check.py (every preset x variant), TLC, the Rocq build and its check,
# then results/SUMMARY.txt. See README.md, "How to run", for the time and memory.
set -u
cd "$(dirname "$0")"
./runpy.sh
./runtlc.sh
(cd rocq && make clean >/dev/null && make) > results/rocq.txt 2>&1
tail -2 results/rocq.txt
./summary.sh > results/SUMMARY.txt
