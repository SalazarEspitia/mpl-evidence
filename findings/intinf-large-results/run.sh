#!/usr/bin/env bash
# IntInf results larger than a block don't share their chunk with what follows (upstream PR 247, issue 126). The
# pair as merged: upstream main before the PR (6384f3815, "before") and the PR's merge commit (9418c55ce, "after"),
# and upstream main ("main"; the weekly watch puts upstream main's head there).
#   intinf  intinf-store (procs 1), intinf-par (procs 4), intinf-bitops (procs 1), top-shift (procs 1 and 4): IntInf
#           results larger than a block, then small objects allocated after them, stored, and checked. Before the
#           PR the result and the objects after it shared a chunk of several blocks, and the write barrier's
#           HM_getChunkOf (which works only in a chunk's first block) went wrong: crashes
#   static  bigvec-seq on the debug runtime (a vector literal of about 23 KB, one statically sized request larger
#           than a block, which PR 247 doesn't change): an assertion stops it on every build; with the PR it is
#           enter()'s new one (soft rows, to show the catch)
# Usage: ./run.sh    Settings: PARTS ("intinf static"), SIDES ("before after main"; "main" alone is the watch's),
# RUNS (3 per row), PROCS (4; 3 under 4 cores), MPL_UP_6384, MPL_UP_9418, MPL_MAIN (existing compilers), and those of
# common/lib.sh.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
PARTS=${PARTS:-intinf static}
for p in $PARTS; do case $p in intinf|static) ;; *) ev_say "unknown part $p (intinf, static)"; exit 2 ;; esac; done
part() { case " $PARTS " in *" $1 "*) return 0 ;; esac; return 1; }
SIDES=${SIDES:-before after main}
RUNS=${RUNS:-3}
if [ -z "${PROCS:-}" ]; then if [ "$(ev_cores)" -ge 4 ]; then PROCS=4; else PROCS=3; fi; fi
build_of() { case $1 in before) echo up-6384 ;; after) echo up-9418 ;; main) echo main ;; *) return 1 ;; esac; }

ev_init intinf-large-results "IntInf results larger than a block (upstream PR 247, issue 126): before and after the merge, and main"
for s in $SIDES; do
  b=$(build_of "$s") || { ev_say "unknown side $s (before, after, main)"; exit 2; }
  M=$(ev_mpl "$b") || exit 1
  if part intinf; then
    for p in intinf-store intinf-par intinf-bitops top-shift; do ev_compile "$M" "$p.$s" "$HERE/$p.mlb" -default-type int64 || exit 1; done
  fi
  if part static; then ev_compile "$M" "bigvec-seq.$s.dbg" "$HERE/bigvec-seq.mlb" -default-type int64 -debug-runtime true || exit 1; fi
done
exp() { # PROGRAM SIDE
  case $2 in
    before) case $1 in intinf-bitops) echo "right (macOS 3 of 3): it checks that the fix keeps the bitwise operations right (fork PR 3's first version broke them)" ;;
                       *) echo "crashes (macOS: bus error, 0 of 3; Linux: segfault)" ;; esac ;;
    *) echo "right in every run" ;;
  esac
}
if part intinf; then
  for s in $SIDES; do
    for i in $(seq 1 "$RUNS"); do ev_run "intinf-store, $s, procs 1" '^intinf-store: ok$' "$EV_O/bin/intinf-store.$s" @mpl procs 1 -- 200; done
    ev_row "intinf-store, $s, procs 1" "$(exp intinf-store "$s")"
    for i in $(seq 1 "$RUNS"); do ev_run "intinf-par, $s, procs $PROCS" '^intinf-par: ok( |$)' "$EV_O/bin/intinf-par.$s" @mpl procs "$PROCS" -- 10; done
    ev_row "intinf-par, $s, procs $PROCS" "$(exp intinf-par "$s")"
    for i in $(seq 1 "$RUNS"); do ev_run "intinf-bitops, $s, procs 1" '^intinf-bitops: ok$' "$EV_O/bin/intinf-bitops.$s" @mpl procs 1 --; done
    ev_row "intinf-bitops, $s, procs 1" "$(exp intinf-bitops "$s")"
    for P in 1 "$PROCS"; do
      for i in $(seq 1 "$RUNS"); do ev_run "top-shift, $s, procs $P" '^top-shift: ok 60206 digits$' "$EV_O/bin/top-shift.$s" @mpl procs "$P" --; done
      ev_row "top-shift, $s, procs $P" "$( [ "$s" = before ] && echo 'right here too (macOS 6 of 6): an edge case for the fix, a large result as the first allocation' || echo 'right in every run (Linux: 1 of 1 at procs 1 and 4)')"
    done
  done
  ev_note "intinf: \`intinf-store 200\` and \`intinf-bitops\` at procs 1, \`intinf-par 10\` at procs $PROCS, \`top-shift\` at procs 1 and $PROCS; $RUNS runs per row. Right: exit 0 and the program's \`ok\` line."
fi
if part static; then
  for s in $SIDES; do
    ev_run "bigvec-seq, debug runtime, $s, procs 1" '^bigvec-seq: ok$' "$EV_O/bin/bigvec-seq.$s.dbg" @mpl procs 1 --
    ev_row "bigvec-seq, debug runtime, $s, procs 1" "$( [ "$s" = before ] && echo "stops on GC_collect's assertion (a request larger than a block)" || echo "stops on enter()'s assertion (the current chunk larger than a block): the intended catch")"
  done
  ev_note "static: \`bigvec-seq\` on the debug runtime, one run per side. Its vector literal of 3,000 non-constant elements is one statically sized allocation of about 23 KB, larger than a block, which the compiler's limit check doesn't split; PR 247 is about requests whose size is known only at run time, and leaves this case as it was (its \"Not fixed\"), but its new assertion in enter() catches it on the debug runtime, as GC_collect's did before. On Linux the release runtime ran it right on main and with the PR (records/)."
fi
ev_finish
