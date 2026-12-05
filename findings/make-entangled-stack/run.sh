#!/usr/bin/env bash
# make_entangled recurses once per pointer it follows and can overflow a worker thread's C stack (issue 269);
# fork PR 38 walks with an explicit stack instead. Upstream main against the fork PR's head, one commit apart in
# the runtime only.
#   t269        the issue's program (two concurrent racy list builds under -detect-entanglement true), release
#               runtime, main and the fix alternating, at three list lengths
#   t269 debug  the fix's debug runtime (its traverseAndCheck walks the same way), one length
#   wide        t269s: the same race with vector payloads, so the walk goes through sequences (the fix's field
#               cursor), three payload layouts, main and the fix alternating
# Usage: ./run.sh    Settings: PARTS ("t269 debug wide"), SIDES ("main fix"; "main" alone is the watch's: no fix
# build, no debug part), RUNS (3 per row), WRUNS (2 per wide row), DRUNS (2), NS ("20000 100000 500000"), PROCS
# (4; 3 under 4 cores), MPL_MAIN, MPL_MES (existing compilers), and those of common/lib.sh.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
PARTS=${PARTS:-t269 debug wide}
part() { case " $PARTS " in *" $1 "*) return 0 ;; esac; return 1; }
for p in $PARTS; do case $p in t269|debug|wide) ;; *) ev_say "unknown part $p (t269, debug, wide)"; exit 2 ;; esac; done
SIDES=${SIDES:-main fix}
side() { case " $SIDES " in *" $1 "*) return 0 ;; esac; return 1; }
side fix || PARTS=$(echo " $PARTS " | sed 's/ debug / /')
RUNS=${RUNS:-3}; WRUNS=${WRUNS:-2}; DRUNS=${DRUNS:-2}
NS=${NS:-20000 100000 500000}
if [ -z "${PROCS:-}" ]; then if [ "$(ev_cores)" -ge 4 ]; then PROCS=4; else PROCS=3; fi; fi
EV_TLIMIT=${MES_TLIMIT:-120}

ev_init make-entangled-stack "make_entangled's recursion and the C stack (issue 269): upstream main against fork PR 38"
DE="-detect-entanglement true"
for b in $SIDES; do
  case $b in main) M=$(ev_mpl main) || exit 1 ;; fix) M=$(ev_mpl mes) || exit 1 ;; *) ev_say "unknown side $b (main, fix)"; exit 2 ;; esac
  # shellcheck disable=SC2086
  if part t269; then ev_compile "$M" "t269.$b" "$HERE/t269.mlb" $DE || exit 1; fi
  # shellcheck disable=SC2086
  if part debug && [ "$b" = fix ]; then ev_compile "$M" t269.fixdbg "$HERE/t269.mlb" $DE -debug true || exit 1; fi
  # shellcheck disable=SC2086
  if part wide; then ev_compile "$M" "t269s.$b" "$HERE/t269s.mlb" $DE || exit 1; fi
done

expect_main() {
  case $1 in
    20000) echo "right (Linux 5 of 5 at procs 4; macOS 20 of 20)" ;;
    100000) echo "right on Linux at procs 4 (9 of 10; it crashes at procs 16); on macOS's 512 KiB worker stacks some runs overflow (procs 8: 4 of 10 right)" ;;
    *) echo "crashes on Linux (procs 4: 0 of 5, SIGSEGV, the stack guard); macOS procs 8: 1 of 10 right (SIGBUS)" ;;
  esac
}
# t269 prints the two lists' lengths (the race loses updates, so any two numbers are right)
OK269='^[0-9]+ [0-9]+$'
if part t269; then
  for n in $NS; do
    for i in $(seq 1 "$RUNS"); do
      for b in $SIDES; do ev_run "t269, $b, procs $PROCS, n $n" "$OK269" "$EV_O/bin/t269.$b" @mpl procs "$PROCS" -- "$n"; done
    done
    side main && ev_row "t269, main, procs $PROCS, n $n" "$(expect_main "$n")"
    side fix && ev_row "t269, fix, procs $PROCS, n $n" "all right (Linux 5 of 5 in every cell up to procs 16; macOS 10 of 10)"
  done
  ev_note "t269: \`t269 N\` (the program of issue 269), compiled with \`-detect-entanglement true\`; $RUNS runs per row, main and the fix alternating, procs $PROCS. Right: exit 0 and two numbers. A crash on main is the worker's C stack overflowing in make_entangled's recursion: SIGSEGV on Linux; on macOS SIGBUS, which shows here as SIGILL: the backtrace handler linked in (segvbt.c) can't run on the overflowed stack, and macOS then kills the program with SIGILL."
fi

if part debug; then
  for i in $(seq 1 "$DRUNS"); do ev_run "t269 debug runtime, fix, procs $PROCS, n 20000" "$OK269" "$EV_O/bin/t269.fixdbg" @mpl procs "$PROCS" -- 20000; done
  ev_row "t269 debug runtime, fix, procs $PROCS, n 20000" "all right, no assertion (Linux 3 of 3 at procs 4; macOS 5 of 5)"
  ev_note "debug: the fix compiled with \`-debug true\` (its traverseAndCheck uses the same explicit stack), $DRUNS runs."
fi

if part wide; then
  for m in vlist vtup2 vvec1; do
    for i in $(seq 1 "$WRUNS"); do
      for b in $SIDES; do ev_run "wide $m, $b, procs $PROCS" ' ok$' "$EV_O/bin/t269s.$b" @mpl procs "$PROCS" -- "$m" 20000 16 100 0 l; done
    done
    side main && ev_row "wide $m, main, procs $PROCS" "macOS: about half the runs overflow the C stack (procs 4); Linux (8 MiB stacks): not run at this size"
    side fix && ev_row "wide $m, fix, procs $PROCS" "all right (macOS: 51 of 51 over every layout and both patterns, procs 4 and 8)"
  done
  ev_note "wide: \`t269s MODE 20000 16 100 0 l\` (issue 269's race with a vector of 16 elements in each list cell: lists only, a tuple with two pointers, nested vectors), $WRUNS runs per row, alternating. Right: exit 0 and \`ok\` (every payload reached is intact). This reaches the fix's sequence branch, which t269's lists never do."
fi
ev_finish
