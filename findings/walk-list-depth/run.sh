#!/usr/bin/env bash
# Walk bug 1, a suspect bit cleared too early: fork PR 55 (fix-walk-list-depth 8575f56d7, change (a): make_entangled
# lists a reached mutable object no deeper than its own heap) against upstream main 41dbc1ad9, on Linux.
#   walkclear ROUNDS WALK      bug 1's reproducer (WALK 0: the control, no walk); lost 0 is right
#   walkgap ROUNDS WALK RD     the same with a gap of two depths (RD 1 or 2: the reader's fork depth)
# Release runtime at procs 4 and 8 (the program needs three tasks running at once), debug runtime at procs 4.
# Usage: ./run.sh    Settings: RUNS (3), and those of common/lib.sh.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
RUNS=${RUNS:-3}
EV_TLIMIT=120
ev_init walk-list-depth "Walk bug 1: main against fork PR 55 (change (a))"
CC=(-cc-opt -Wno-error=incompatible-pointer-types)
for b in main w55; do
  case $b in main) r=up-41db ;; *) r=w55-8575 ;; esac   # the builds' names in common/refs.sh
  m=$(ev_mpl $r) || exit 1
  for p in walkclear walkgap; do
    ev_compile "$m" "$p.$b" "$HERE/$p.mlb" "${CC[@]}" || exit 1
    ev_compile "$m" "$p.$b.dbg" "$HERE/$p.mlb" -debug true "${CC[@]}" || exit 1
  done
done
WC='^walkclear rounds .* lost 0 '; WG='^walkgap rounds .* lost 0 '
for i in $(seq 1 "$RUNS"); do
  for b in main w55; do for p in 4 8; do
    ev_run "walkclear, release: $b, procs $p" "$WC" "$EV_O/bin/walkclear.$b" @mpl procs "$p" -- 200 1
    ev_run "walkgap, release: $b, procs $p, rd 2" "$WG" "$EV_O/bin/walkgap.$b" @mpl procs "$p" -- 200 1 2
  done
  ev_run "walkgap, release: $b, procs 4, rd 1" "$WG" "$EV_O/bin/walkgap.$b" @mpl procs 4 -- 200 1 1
  done
done
for i in 1 2; do for b in main w55; do
  ev_run "walkclear, debug runtime: $b, procs 4" "$WC" "$EV_O/bin/walkclear.$b.dbg" @mpl procs 4 -- 200 1
  ev_run "walkgap, debug runtime: $b, procs 4, rd 2" "$WG" "$EV_O/bin/walkgap.$b.dbg" @mpl procs 4 -- 200 1 2
done; done
for b in main w55; do
  ev_run "control (no walk): walkclear, $b, procs 4" "$WC" "$EV_O/bin/walkclear.$b" @mpl procs 4 -- 200 0
  ev_run "control (no walk): walkgap, $b, procs 4" "$WG" "$EV_O/bin/walkgap.$b" @mpl procs 4 -- 200 0 2
done
for b in main w55; do
  for p in 4 8; do
    ev_row "walkclear, release: $b, procs $p" "$( [ $b = w55 ] && echo 'right (0 lost)' || echo 'wrong (writes lost)')"
    ev_row "walkgap, release: $b, procs $p, rd 2" "$( [ $b = w55 ] && echo 'right (0 lost)' || echo 'wrong (writes lost)')"
  done
  ev_row "walkgap, release: $b, procs 4, rd 1" "$( [ $b = w55 ] && echo 'right (0 lost)' || echo 'wrong (writes lost)')"
  ev_row "walkclear, debug runtime: $b, procs 4" "$( [ $b = w55 ] && echo 'right, no assertion' || echo 'wrong (writes lost), no assertion')"
  ev_row "walkgap, debug runtime: $b, procs 4, rd 2" "$( [ $b = w55 ] && echo 'right, no assertion' || echo 'wrong (writes lost), no assertion')"
  ev_row "control (no walk): walkclear, $b, procs 4" "right"
  ev_row "control (no walk): walkgap, $b, procs 4" "right"
done
ev_note "Builds: main = upstream 41dbc1ad9; w55 = fix-walk-list-depth 8575f56d7 (fork PR 55: one commit, main 41dbc1ad9 merged in). A run is right when the program's summary line says lost 0."
ev_finish
