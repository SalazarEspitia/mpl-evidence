#!/usr/bin/env bash
# Heap blocks aligned to the block size when it is larger than a page, and block sizes that aren't powers of two
# refused (upstream PR 251). The pair as merged: upstream main before the PR (f541b82d5, "before") and the PR's
# merge commit (254325b59, "after"), and upstream main ("main"; the weekly watch puts upstream main's head there).
#   sizes  trivial.sml (any program will do) at @mpl block-size 32K, 64K and 128K, procs 1 and 4: before the PR
#          mmap gave page-aligned blocks, and blockOf (which rounds a pointer down to the block size) found the
#          wrong block: on Linux x86-64 every procs-4 run segfaulted
#   48K    block-size 48K (not a power of two): refused with "block-size must be a power of two" since the PR
# Usage: ./run.sh    Settings: SIDES ("before after main"; "main" alone is the watch's), RUNS (2 per row),
# SIZES ("32K 64K 128K"), MPL_UP_F541, MPL_UP_2543, MPL_MAIN (existing compilers), and those of common/lib.sh.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
SIDES=${SIDES:-before after main}
RUNS=${RUNS:-2}
SIZES=${SIZES:-32K 64K 128K}
EV_TLIMIT=${BS_TLIMIT:-60}
build_of() { case $1 in before) echo up-f541 ;; after) echo up-2543 ;; main) echo main ;; *) return 1 ;; esac; }

ev_init block-size-alignment "Blocks aligned to the block size (upstream PR 251): before and after the merge, and main"
for s in $SIDES; do
  b=$(build_of "$s") || { ev_say "unknown side $s (before, after, main)"; exit 2; }
  M=$(ev_mpl "$b") || exit 1
  ev_compile "$M" "trivial.$s" "$HERE/trivial.mlb" -default-type int64 || exit 1
done
for s in $SIDES; do
  for bs in $SIZES; do
    for p in 1 4; do
      for i in $(seq 1 "$RUNS"); do
        ev_run "block-size $bs, $s, procs $p" "^x  procs=$p\$" "$EV_O/bin/trivial.$s" @mpl procs "$p" block-size "$bs" -- x
      done
      if [ "$s" = before ]; then
        ev_row "block-size $bs, $s, procs $p" "$( [ "$p" = 4 ] && echo 'Linux x86-64: crashes (0 of 5 right at each size); macOS: most runs crash' || echo 'right on Linux (5 of 5); macOS: most runs crash')"
      else ev_row "block-size $bs, $s, procs $p" "right"; fi
    done
  done
  out=$EV_O/runs/block-size-48K.$s.txt
  ev_exec "$out" "$EV_O/bin/trivial.$s" @mpl procs 1 block-size 48K -- x
  if grep -q 'block-size must be a power of two' "$out"; then t="refused as not a power of two (exit $EV_RC)"
  elif [ "$EV_STATUS" = exit ] && [ "$EV_RC" = 0 ]; then t="accepted (exit 0)"
  else t="exit $EV_RC ($EV_STATUS): $(grep -a -v '^segv-bt' "$out" | tail -1 | cut -c1-90)"; fi
  ev_row_text "block-size 48K, $s" "$t" "$( [ "$s" = before ] && echo 'refused only by an unrelated check (alloc-blocks-min-size), or accepted' || echo 'refused as not a power of two')"
done
ev_note "\`trivial x\` at \`@mpl procs P block-size B\`, $RUNS runs per row. Right: exit 0 and the argument printed. 48K: one run per side; the row says how the runtime answered."
ev_finish
