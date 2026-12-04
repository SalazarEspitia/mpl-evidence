#!/bin/sh
# The review's experiments (../NOTE.md): exp.py patches model/check.py (the published check.py, unchanged) at
# run time.  Usage: sh run1.sh   (from any directory); the outputs go to results/.
cd "$(dirname "$0")" || exit 1
mkdir -p results
python3 -I exp.py model e1 > results/e1.route.txt 2>&1
python3 -I exp.py model e1 "window pinned mixed solo nest" main > results/e1.main.txt 2>&1
python3 -I exp.py model noa1 > results/noa1.route.txt 2>&1
python3 -I exp.py model split "drift pinned mixed ccd ccj" > results/split.route.txt 2>&1
python3 -I exp.py model split-noa1 "drift pinned mixed ccd ccj" > results/split-noa1.route.txt 2>&1
