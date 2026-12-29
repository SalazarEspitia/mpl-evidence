#!/usr/bin/env bash
# A concurrent collection (CC) drops remembered entries it needs when the heap's depth has dropped since the collection was
# registered: upstream main 45d66a4e0 against the same with fork PR 85 (fix-cc-filter-depth 2b94ac9de).
#   onecc      one task stores 60,000 strings in its sibling's array, starts a CC of its own heap, and joins at once
#   oneccctl   the control: the same, but it allocates before the join, so the CC ends first
# Both print "right", or "WRONG N" with the number of wrong elements. Default options; builds alternate run by run.
# Usage: ./run.sh    Settings: RUNS (20), CRUNS (10: the control), and those of common/lib.sh.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
RUNS=${RUNS:-20}; CRUNS=${CRUNS:-10}
EV_TLIMIT=60
ev_init cc-filter-depth "A concurrent collection frees reachable objects after a join: main against fork PR 85"
build_of() { case $1 in main) echo up-45d6 ;; *) echo ccfd-45d6 ;; esac; }   # common/refs.sh
for b in main 85; do
  m=$(ev_mpl "$(build_of $b)") || exit 1
  for p in onecc oneccctl; do ev_compile "$m" "$p.$b" "$HERE/$p.mlb" || exit 1; done
done
for i in $(seq 1 "$RUNS"); do for p in 2 4; do for b in main 85; do
  ev_run "one collection, procs $p: $b" '^right$' "$EV_O/bin/onecc.$b" @mpl procs $p --
done; done; done
for i in $(seq 1 "$CRUNS"); do for b in main 85; do
  ev_run "control, procs 4: $b" '^right$' "$EV_O/bin/oneccctl.$b" @mpl procs 4 --
done; done
for p in 2 4; do
  ev_row "one collection, procs $p: main" "wrong or crashed in nearly every run"
  ev_row "one collection, procs $p: 85" "right"
done
ev_row "control, procs 4: main" "right"
ev_row "control, procs 4: 85" "right"
ev_note "Builds: main = upstream 45d66a4e0; 85 = the same with fix-cc-filter-depth 2b94ac9de (fork PR 85) merged in. The programs' source is in this folder."
ev_finish
