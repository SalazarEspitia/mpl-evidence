#!/usr/bin/env bash
# TEMPORARY (branch tmp-rootassert, not for merging). On upstream main 330541cb9 (main) and 45d66a4e0 (old), debug and release runtime:
#   rootwrite  a task stores an object of the root heap in a concurrent task's array; control: no store; own: it stores an object of its own heap
#   onecc, oneccctl  the programs of findings/cc-filter-depth, main in debug only, at the default block size and at 16K and 64K
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
RUNS=${RUNS:-10}
EV_TLIMIT=60
ev_init root-assert "A root-heap object stored in a concurrent task's object, debug runtime"
for b in main old; do
  n=up-3305
  [ $b = old ] && n=up-45d6
  m=$(ev_mpl $n) || exit 1
  for p in rootwrite control own; do
    ev_compile "$m" $p.$b "$HERE/$p.mlb" || exit 1
    ev_compile "$m" $p.$b-dbg "$HERE/$p.mlb" -debug-runtime true || exit 1
  done
  if [ $b = main ]; then
    for p in onecc oneccctl; do ev_compile "$m" $p.main-dbg "$HERE/$p.mlb" -debug-runtime true || exit 1; done
  fi
done
for i in $(seq 1 "$RUNS"); do
  for n in 2 4; do
    for p in rootwrite control own; do
      for b in main main-dbg old old-dbg; do
        ev_run "$p, procs $n: $b" '^right$' "$EV_O/bin/$p.$b" @mpl procs $n --
      done
    done
  done
done
for i in 1 2 3 4 5; do
  for p in onecc oneccctl; do
    ev_run "$p, debug, procs 4, block size default" '^right$' "$EV_O/bin/$p.main-dbg" @mpl procs 4 --
    for s in 16K 64K; do
      ev_run "$p, debug, procs 4, block size $s" '^right$' "$EV_O/bin/$p.main-dbg" @mpl procs 4 block-size $s --
    done
  done
done
for p in rootwrite control own; do
  for n in 2 4; do
    for b in main main-dbg old old-dbg; do
      e=right
      case $p-$b in rootwrite-*-dbg) e="stops at the assertion" ;; esac
      ev_row "$p, procs $n: $b" "$e"
    done
  done
done
for p in onecc oneccctl; do
  for s in default 16K 64K; do ev_row "$p, debug, procs 4, block size $s" "-"; done
done
ev_finish
