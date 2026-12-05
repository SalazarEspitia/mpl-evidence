#!/usr/bin/env bash
# toBignum's debug assertion compares only an IntInf header's type index and valid bit (upstream PR 259, issue 257).
# The pair as merged: upstream main before the PR (a3c3237c8, "before") and the PR's merge commit (ddb5b5c08,
# "after"), and upstream main ("main"; the weekly watch puts upstream main's head there). Both programs compiled
# with -debug-runtime true:
#   pin     issue 257's example: an IntInf stored into a shallower heap (pinned) and read back; before the PR the
#           debug runtime's toBignum assertion fails on the pin bits (procs 1)
#   markpr  par branches that only read IntInfs while a collection marks them; before the PR the assertion fails
#           on the mark bit (procs 4)
# Usage: ./run.sh    Settings: SIDES ("before after main"; "main" alone is the watch's), RUNS (5 per row),
# MPL_UP_A3C3, MPL_UP_DDB5, MPL_MAIN (existing compilers), and those of common/lib.sh.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
SIDES=${SIDES:-before after main}
RUNS=${RUNS:-5}
if [ -z "${PROCS:-}" ]; then if [ "$(ev_cores)" -ge 4 ]; then PROCS=4; else PROCS=3; fi; fi
build_of() { case $1 in before) echo up-a3c3 ;; after) echo up-ddb5 ;; main) echo main ;; *) return 1 ;; esac; }

ev_init intinf-pinned-header "toBignum's assertion and an IntInf's pin and mark bits, debug runtime (upstream PR 259, issue 257): before and after the merge, and main"
for s in $SIDES; do
  b=$(build_of "$s") || { ev_say "unknown side $s (before, after, main)"; exit 2; }
  M=$(ev_mpl "$b") || exit 1
  for p in pin markpr; do ev_compile "$M" "$p.$s" "$HERE/$p.mlb" -default-type int64 -debug-runtime true || exit 1; done
done
for s in $SIDES; do
  for P in 1 "$PROCS"; do
    for i in $(seq 1 "$RUNS"); do ev_run "pin, debug runtime, $s, procs $P" '^1267650600228229401496703205378$' "$EV_O/bin/pin.$s" @mpl procs "$P" --; done
    # heartbeat-us 5000 and block-size 16K: markpr's debug runs take 0.3-0.8 s on a Mac (M5 Pro) and on a 16-core
    # WSL2 machine, but 50-120 s or more on GitHub's runners (macOS 3 vCPUs, Linux 4), on every build. The debug
    # runtime checks the chunk lists each time a heartbeat (every 500 us by default) enters the runtime; on a slower,
    # shared machine those checks take about as long as the interval and the program barely moves. Ten times fewer
    # heartbeats, and macOS's block size on Linux, keep it well under that. Release builds don't run those checks.
    for i in $(seq 1 "$RUNS"); do ev_run "markpr, debug runtime, $s, procs $P" '^0$' "$EV_O/bin/markpr.$s" @mpl procs "$P" block-size 16K heartbeat-us 5000 --; done
    if [ "$s" = before ]; then
      if [ "$P" = 1 ]; then ev_row "pin, debug runtime, $s, procs $P" "toBignum's assertion fails (Linux: the pin bits)"; ev_row "markpr, debug runtime, $s, procs $P" "right (Linux)"
      else ev_row "pin, debug runtime, $s, procs $P" "right on Linux at procs 4; macOS: the assertion (5 of 5)"; ev_row "markpr, debug runtime, $s, procs $P" "toBignum's assertion fails (Linux: 3 of 3 at procs 4; the mark bit)"; fi
    else
      ev_row "pin, debug runtime, $s, procs $P" "right: prints 2^100 + 2"; ev_row "markpr, debug runtime, $s, procs $P" "right: prints 0"
    fi
  done
done
ev_note "pin and markpr compiled with \`-debug-runtime true\`, $RUNS runs per row at procs 1 and $PROCS. Right: exit 0 and the expected value (pin: 1267650600228229401496703205378; markpr: 0)."
ev_finish
