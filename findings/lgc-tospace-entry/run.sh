#!/usr/bin/env bash
# A local collection drops the remembered entry of an object that an entangled read pinned while the collection
# ran: fork PR 83 (fix-lgc-tospace-entry c259c8eb9) against upstream main 45d66a4e0, and the same on top of fork PR 82
# (fix-cc-chain-suspect 83fbbe534), whose rare failures in this test fit this bug.
#   ccsusd MODE N STEPS ROUNDS     the stress test (its header says what a round does); "wrong 0" is right
# Release runtime at procs 4, builds alternating run by run; then the debug runtime.
# The failure is rare (about one run in 100 to 300 on main), so main's rows are soft: a run here may show none.
# Issue 287's bug, open upstream, can crash this test too, with or without fork PR 83. So the folder also runs fork PR 83 with
# fork PR 52 (fix-src-acq-window 16033e420), which closes that one, and fork PR 83's first version (e56dced85) to compare.
# Usage: ./run.sh    Settings: RUNS (150: main and 83; when set, also the default of RUNS52), RUNS52 (50: 83 + 52, and 83's
# first version), RUNS82 (50: 82 and 82 + 83), DRUNS (2: debug runtime), and those of common/lib.sh.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
RUNS52=${RUNS52:-${RUNS:-50}}; RUNS=${RUNS:-150}; RUNS82=${RUNS82:-50}; DRUNS=${DRUNS:-2}
EV_TLIMIT=60
ev_init lgc-tospace-entry "A local collection drops a pinned object's remembered entry: main against fork PR 83"
CC=(-cc-opt -Wno-error=incompatible-pointer-types)
build_of() { case $1 in main) echo up-45d6 ;; 83) echo t83-c259 ;; 82) echo s82-45d6 ;; "83 + 52") echo t83p52-45d6 ;; "83, first version") echo t83v1-45d6 ;; *) echo s82t83-45d6 ;; esac; }   # common/refs.sh
bin_of() { case $1 in "82 + 83") echo s82t83 ;; "83 + 52") echo s83p52 ;; "83, first version") echo b83v1 ;; *) echo "b$1" ;; esac; }
for b in main 83 82 "82 + 83" "83 + 52" "83, first version"; do
  m=$(ev_mpl "$(build_of "$b")") || exit 1
  ev_compile "$m" "ccsusd.$(bin_of "$b")" "$HERE/ccsusd.mlb" "${CC[@]}" || exit 1
  case $b in main|83) ev_compile "$m" "ccsusd.$(bin_of "$b").dbg" "$HERE/ccsusd.mlb" -debug true "${CC[@]}" || exit 1 ;; esac
done
OK='^rounds [0-9]+ exercised [1-9][0-9]* wrong 0$'
for i in $(seq 1 "$RUNS"); do for b in main 83; do
  ev_run "stress, early, release: $b" "$OK" "$EV_O/bin/ccsusd.$(bin_of "$b")" @mpl procs 4 -- early 20000 4000000 10
done; done
for i in $(seq 1 "$RUNS52"); do for b in "83 + 52" "83, first version"; do
  ev_run "stress, early, release: $b" "$OK" "$EV_O/bin/ccsusd.$(bin_of "$b")" @mpl procs 4 -- early 20000 4000000 10
done; done
for i in $(seq 1 "$RUNS82"); do for b in 82 "82 + 83"; do
  ev_run "stress, early, release: $b" "$OK" "$EV_O/bin/ccsusd.$(bin_of "$b")" @mpl procs 4 -- early 20000 4000000 10
done; done
# the debug runtime's heap checks at each heartbeat can take longer than the default 500 us on Linux
EV_TLIMIT=300
for i in $(seq 1 "$DRUNS"); do for b in main 83; do
  ev_run "stress, early, debug runtime: $b" "$OK" "$EV_O/bin/ccsusd.$(bin_of "$b").dbg" @mpl procs 4 heartbeat-us 5000 -- early 20000 4000000 3
done; done
ev_row "stress, early, release: main" "rarely wrong (a kept cell holds a newer allocation); a run here may show none"
ev_row "stress, early, release: 83" "never wrong; a rare crash (issue 287)"
ev_row "stress, early, release: 83 + 52" "right"
ev_row "stress, early, release: 83, first version" "never wrong; a rare crash (issue 287)"
ev_row "stress, early, release: 82" "rarely wrong or crashed, as main"
ev_row "stress, early, release: 82 + 83" "never wrong; a rare crash (issue 287)"
ev_row "stress, early, debug runtime: main" "right in these few runs, no assertion"
ev_row "stress, early, debug runtime: 83" "right, no assertion"
ev_note "Builds: main = upstream 45d66a4e0; 83 = fix-lgc-tospace-entry c259c8eb9 (fork PR 83, one commit on that main); 82 = that main with fix-cc-chain-suspect 83fbbe534 (fork PR 82) merged in; 82 + 83 = the two merged; 83 + 52 = fork PR 83 with fix-src-acq-window 16033e420 (fork PR 52) merged in; 83, first version = that main with e56dced85 merged in. A run is right when the program's summary line says wrong 0. Release runs: 10 rounds; debug runs: 3 rounds, heartbeat-us 5000."
ev_finish
