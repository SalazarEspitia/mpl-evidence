#!/usr/bin/env bash
# The debug runtime's assertions walk every chunk of the interrupted thread's heap at each heartbeat: upstream main
# 45d66a4e0 against the same with fork PR 84 (fix-dbg-heartbeat-walk 80954c830), debug runtime, procs 4.
#   bigheap MB FIB   keep MB megabytes of small objects live, then compute a parallel fib
# A run is right when it finishes and its list has the right length. main's rows at the default heartbeat hang, so each
# costs the time limit. The small heap and the longer heartbeat are controls. Builds alternate run by run.
# Usage: ./run.sh    Settings: RUNS (3), HB_TLIMIT (90 s), and those of common/lib.sh.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
RUNS=${RUNS:-3}
EV_TLIMIT=${HB_TLIMIT:-90}
ev_init dbg-heartbeat-walk "The debug runtime with a large live heap at the default heartbeat: main against fork PR 84"
build_of() { case $1 in main) echo up-45d6 ;; *) echo dbghb-45d6 ;; esac; }   # common/refs.sh
for b in main 84; do
  m=$(ev_mpl "$(build_of $b)") || exit 1
  ev_compile "$m" "bigheap.$b" "$HERE/bigheap.mlb" -debug-runtime true || exit 1
done
OK='^bigheap .* len ok'
for i in $(seq 1 "$RUNS"); do for b in main 84; do
  ev_run "100 MB live, default heartbeat: $b" "$OK" "$EV_O/bin/bigheap.$b" @mpl procs 4 -- 100 40
  ev_run "10 MB live, default heartbeat: $b" "$OK" "$EV_O/bin/bigheap.$b" @mpl procs 4 -- 10 36
  ev_run "100 MB live, heartbeat-us 5000: $b" "$OK" "$EV_O/bin/bigheap.$b" @mpl procs 4 heartbeat-us 5000 -- 100 40
done; done
ev_row "100 MB live, default heartbeat: main" "hung"
ev_row "100 MB live, default heartbeat: 84" "right"
ev_row "10 MB live, default heartbeat: main" "right"
ev_row "10 MB live, default heartbeat: 84" "right"
ev_row "100 MB live, heartbeat-us 5000: main" "right"
ev_row "100 MB live, heartbeat-us 5000: 84" "right"
ev_note "Builds: main = upstream 45d66a4e0; 84 = the same with fix-dbg-heartbeat-walk 80954c830 (fork PR 84) merged in; both with -debug-runtime true. The default heartbeat is 500 us. The limit is ${EV_TLIMIT} s per run."
ev_finish
