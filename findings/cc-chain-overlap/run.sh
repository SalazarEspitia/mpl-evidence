#!/usr/bin/env bash
# Issue 317: two overlapping concurrent collections (CCs) of one chain can free an object the program still reaches.
#   lost      the issue's program; prints "right 3000000" or "WRONG 3000000"
#   lostctl   its control: the same, with the object kept live by its first holder
#   filter    the filter's other case (an entry with no holder), ROUNDS rounds per run
# lost and filter run on upstream main with default options and with max-cc-chain-length 1, in turn; that setting keeps a CC from
# starting while another one is in its chain. All need at least 3 processors.
# Usage: ./run.sh    Settings: RUNS (20 per row), FRUNS (10: filter), CRUNS (10: the control), ROUNDS (3), P (4; 3 under 4 cores), and common/lib.sh's.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
RUNS=${RUNS:-20}; FRUNS=${FRUNS:-10}; CRUNS=${CRUNS:-10}; ROUNDS=${ROUNDS:-3}
if [ -z "${P:-}" ]; then if [ "$(ev_cores)" -ge 4 ]; then P=4; else P=3; fi; fi
EV_TLIMIT=60
ev_init cc-chain-overlap "Two overlapping concurrent collections of one chain free reachable objects: default options against max-cc-chain-length 1"
m=$(ev_mpl up-45d6) || exit 1
for p in lost lostctl filter; do ev_compile "$m" "$p" "$HERE/$p.mlb" || exit 1; done
B=$EV_O/bin
for i in $(seq 1 "$RUNS"); do
  ev_run "the issue's program, default" '^right 3000000$' "$B/lost" @mpl procs "$P" --
  ev_run "the issue's program, chain length 1" '^right 3000000$' "$B/lost" @mpl procs "$P" max-cc-chain-length 1 --
done
for i in $(seq 1 "$CRUNS"); do ev_run "the control, default" '^right 3000000$' "$B/lostctl" @mpl procs "$P" --; done
for i in $(seq 1 "$FRUNS"); do
  ev_run "the filter's other case, default" "^right $ROUNDS\$" "$B/filter" @mpl procs "$P" -- "$ROUNDS"
  ev_run "the filter's other case, chain length 1" "^right $ROUNDS\$" "$B/filter" @mpl procs "$P" max-cc-chain-length 1 -- "$ROUNDS"
done
ev_row "the issue's program, default" "wrong or crashed in many runs (it depends on timing)"
ev_row "the issue's program, chain length 1" "right"
ev_row "the control, default" "right"
ev_row "the filter's other case, default" "wrong or crashed in most runs"
ev_row "the filter's other case, chain length 1" "right"
ev_note "One build, upstream main 45d66a4e0; procs $P. \"chain length 1\" is the runtime option \`max-cc-chain-length 1\` (the default is 3). The other case runs $ROUNDS rounds per run and is right only when all are."
ev_finish
