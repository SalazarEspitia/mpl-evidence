#!/usr/bin/env bash
# TEMPORARY (branch tmp-start40, not for merging): main's debug build hung in 2 of 100 starts at procs 2 on Linux aarch64 (mm-start, run
# 53103280366). Many more starts of main and fork PR 40 (pir), of an empty program and of start.sml, with every thread's stack at a hang.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
RUNS=${RUNS:-2000}
ev_init start-hang "Starts that hang: main against fork PR 40, both on upstream main 330541cb9"
command -v gdb > /dev/null || { sudo apt-get update -q > /dev/null 2>&1; sudo apt-get install -y -q gdb > /dev/null 2>&1; }
command -v gdb >&2 || ev_say "no gdb: hangs are counted without stacks"
for b in main pir; do
  m=$(ev_mpl $b) || exit 1
  for p in empty start; do
    ev_compile "$m" $p.$b "$HERE/$p.mlb" || exit 1
    ev_compile "$m" $p.$b-dbg "$HERE/$p.mlb" -debug-runtime true || exit 1
  done
done
B=$EV_O/bin
# Where the start flag and the count are: in one 64-byte cache line or in two?
for f in "$B"/empty.* "$B"/start.*; do
  case $f in *.log) continue ;; esac
  x=$(nm "$f" | awk '$3 == "Proc_beginInit" { print $1 }'); y=$(nm "$f" | awk '$3 == "Proc_initializedCount" { print $1 }')
  if [ $((0x$x / 64)) = $((0x$y / 64)) ]; then l=one; else l=two; fi
  ev_say "LAYOUT $(basename "$f"): flag $x, count $y, $l cache line(s)"
done
python3 "$HERE/starts.py" "$RUNS" 5 "$EV_O/runs.tsv" 46368 \
  "empty, debug, procs 2: main" "$B/empty.main-dbg" 2 "empty, debug, procs 2: pir" "$B/empty.pir-dbg" 2 \
  "fib, debug, procs 2: main" "$B/start.main-dbg" 2 "fib, debug, procs 2: pir" "$B/start.pir-dbg" 2 \
  "empty, release, procs 2: main" "$B/empty.main" 2 "empty, release, procs 2: pir" "$B/empty.pir" 2 \
  "fib, release, procs 2: main" "$B/start.main" 2 "fib, release, procs 2: pir" "$B/start.pir" 2
for p in empty fib; do
  for k in debug release; do
    for b in main pir; do ev_row "$p, $k, procs 2: $b" "right"; done
  done
done
ev_finish
