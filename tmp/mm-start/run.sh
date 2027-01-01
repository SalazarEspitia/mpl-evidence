#!/usr/bin/env bash
# TEMPORARY (branch tmp-mm3305): a short parallel program started RUNS (100) times at each of procs 1, 2, 4 and 8, release and debug runtime.
set -u
HERE=$(cd "$(dirname "$0")" && pwd); . "$HERE/../../common/lib.sh"; RUNS=${RUNS:-100}; EV_TLIMIT=30; EV_KEEP=failed
ev_init mm-start "Start-up: fork PR 40 (pir) against main, both on upstream main 330541cb9"
for b in main pir; do m=$(ev_mpl $b) || exit 1; ev_compile "$m" start.$b "$HERE/start.mlb" || exit 1; ev_compile "$m" start.$b-dbg "$HERE/start.mlb" -debug-runtime true || exit 1; done
for i in $(seq 1 "$RUNS"); do for p in 1 2 4 8; do for b in main pir main-dbg pir-dbg; do ev_run "start-up, procs $p: $b" '^46368$' "$EV_O/bin/start.$b" @mpl procs $p --; done; done; done
for p in 1 2 4 8; do for b in main pir main-dbg pir-dbg; do ev_row "start-up, procs $p: $b" "right"; done; done
ev_finish
