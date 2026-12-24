#!/usr/bin/env bash
# Walk bug 2, a re-walked root with no remembered entry: fork PR 56 (fix-root-entry-rfixed b9baf1ff8: RFixed, the
# walk's root gets a remembered-set entry whenever it is managed, then the guard for the debug assertion) against
# upstream main 41dbc1ad9, on Linux.
#   rootentry ROUNDS REWALK [YLEN]   the reproducer (REWALK 0: the control); damaged 0 invalid 0 is right
#   rootimm ROUNDS REWALK            the same with an immutable root
#   stalesrc write                   a program for the debug assertion after the root's entry: a stale PIN_ANY source
#                                    in the root heap; both builds stop at it in a few runs (the stop exists on main),
#                                    so this row counts the stops and has no expectation
# main's release rows run with 3 and 100 rounds: on macOS they are damaged or crash; on Linux CI the freed memory was
# not reused before the read (0 damaged in 618 rounds), while main's debug runtime stops at the freed chunk's suspect
# count in every run. So main's release rows have no expectation here and its debug row a soft one.
# Settings: RUNS (3), SRUNS (40), and those of common/lib.sh.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
RUNS=${RUNS:-3}; SRUNS=${SRUNS:-40}
EV_TLIMIT=120
ev_init root-entry-rfixed "Walk bug 2: main against fork PR 56 (RFixed)"
CC=(-cc-opt -Wno-error=incompatible-pointer-types)
for b in main r56; do
  case $b in main) r=up-41db ;; *) r=r56-b9ba ;; esac   # the builds' names in common/refs.sh
  m=$(ev_mpl $r) || exit 1
  for p in rootentry rootimm; do
    ev_compile "$m" "$p.$b" "$HERE/$p.mlb" "${CC[@]}" || exit 1
    ev_compile "$m" "$p.$b.dbg" "$HERE/$p.mlb" -debug true "${CC[@]}" || exit 1
  done
  ev_compile "$m" "stalesrc.$b.dbg" "$HERE/stalesrc.mlb" -debug true "${CC[@]}" || exit 1
done
RE='^rootentry rounds .* damaged 0 invalid 0 '; RI='^rootimm rounds .* damaged 0 invalid 0 '
for i in $(seq 1 "$RUNS"); do
  ev_run "rootentry, release: main, procs 4" "$RE" "$EV_O/bin/rootentry.main" @mpl procs 4 -- 3 1
  ev_run "rootimm, release: main, procs 4" "$RI" "$EV_O/bin/rootimm.main" @mpl procs 4 -- 3 1
  ev_run "rootentry, release: main, procs 4, 100 rounds" "$RE" "$EV_O/bin/rootentry.main" @mpl procs 4 -- 100 1
  ev_run "rootimm, release: main, procs 4, 100 rounds" "$RI" "$EV_O/bin/rootimm.main" @mpl procs 4 -- 100 1
  ev_run "rootentry, release: r56, procs 4" "$RE" "$EV_O/bin/rootentry.r56" @mpl procs 4 -- 100 1
  ev_run "rootentry, release: r56, procs 8" "$RE" "$EV_O/bin/rootentry.r56" @mpl procs 8 -- 100 1
  ev_run "rootentry, release: r56, procs 4, small Y" "$RE" "$EV_O/bin/rootentry.r56" @mpl procs 4 -- 30 1 4
  ev_run "rootimm, release: r56, procs 4" "$RI" "$EV_O/bin/rootimm.r56" @mpl procs 4 -- 100 1
done
for i in 1 2; do
  ev_run "rootentry, debug runtime: main, procs 4" "$RE" "$EV_O/bin/rootentry.main.dbg" @mpl procs 4 -- 3 1
  ev_run "rootentry, debug runtime: r56, procs 4" "$RE" "$EV_O/bin/rootentry.r56.dbg" @mpl procs 4 -- 100 1
  ev_run "rootentry, debug runtime: r56, procs 8" "$RE" "$EV_O/bin/rootentry.r56.dbg" @mpl procs 8 -- 100 1
  ev_run "rootimm, debug runtime: r56, procs 4" "$RI" "$EV_O/bin/rootimm.r56.dbg" @mpl procs 4 -- 100 1
done
for b in main r56; do
  ev_run "control (no re-walk): rootentry, $b, procs 4" "$RE" "$EV_O/bin/rootentry.$b" @mpl procs 4 -- 50 0
  ev_run "control (no re-walk): rootimm, $b, procs 4" "$RI" "$EV_O/bin/rootimm.$b" @mpl procs 4 -- 50 0
done
EV_TLIMIT=40
for i in $(seq 1 "$SRUNS"); do for b in main r56; do
  ev_run "stalesrc, debug runtime: $b, procs 4" '^end$' "$EV_O/bin/stalesrc.$b.dbg" @mpl procs 4 -- write
done; done
for r in "rootentry, release: main, procs 4" "rootimm, release: main, procs 4" \
         "rootentry, release: main, procs 4, 100 rounds" "rootimm, release: main, procs 4, 100 rounds"; do
  ev_row "$r" "macOS: damaged or crashed; Linux CI: right (the freed memory not yet reused)"; done
ev_row "rootentry, debug runtime: main, procs 4" "stops at an assertion or wrong"
for r in "rootentry, release: r56, procs 4" "rootentry, release: r56, procs 8" "rootentry, release: r56, procs 4, small Y" \
         "rootimm, release: r56, procs 4"; do ev_row "$r" "right"; done
for r in "rootentry, debug runtime: r56, procs 4" "rootentry, debug runtime: r56, procs 8" "rootimm, debug runtime: r56, procs 4"; do
  ev_row "$r" "right, no assertion"; done
for b in main r56; do
  ev_row "control (no re-walk): rootentry, $b, procs 4" "right"
  ev_row "control (no re-walk): rootimm, $b, procs 4" "right"
done
for b in main r56; do ev_row "stalesrc, debug runtime: $b, procs 4" "right, but for a few stops at decheck.c, on both builds"; done
ev_note "Builds: main = upstream 41dbc1ad9; r56 = fix-root-entry-rfixed b9baf1ff8 (fork PR 56: two commits, main 41dbc1ad9 merged in). rootentry/rootimm are right when the summary line says damaged 0 invalid 0; stalesrc when it reaches its last line."
ev_finish
