#!/usr/bin/env bash
# The debug runtime without the 8 GB memset of decheck's synch-depths table (upstream PR 245). The pair as merged:
# upstream main before the PR (f1d78f463, "before") and the PR's merge commit (f541b82d5, "after"), and upstream
# main ("main"; the weekly watch puts upstream main's head there).
#   trivial.sml (any program will do) compiled with -debug-runtime true, run at procs 2 under a memory cap
#   (DM_MEM_MB, 1000): before the PR the runtime's start-up memsets an 8 GB table and the cap kills it; with the
#   PR it peaks at a few MB.
# Usage: ./run.sh    Settings: SIDES ("before after main"; "main" alone is the watch's), RUNS (3 per row),
# DM_MEM_MB (1000), MPL_UP_F1D7, MPL_UP_F541, MPL_MAIN (existing compilers), and those of common/lib.sh.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
EV_POLL=${EV_POLL:-0.05}   # sample often: the memset reaches the cap within a fraction of a second
. "$HERE/../../common/lib.sh"
SIDES=${SIDES:-before after main}
RUNS=${RUNS:-3}
EV_MEM_MB=${DM_MEM_MB:-1000}
build_of() { case $1 in before) echo up-f1d7 ;; after) echo up-f541 ;; main) echo main ;; *) return 1 ;; esac; }

ev_init decheck-memset "The debug runtime's synch-depths table without a memset (upstream PR 245): before and after the merge, and main"
for s in $SIDES; do
  b=$(build_of "$s") || { ev_say "unknown side $s (before, after, main)"; exit 2; }
  M=$(ev_mpl "$b") || exit 1
  ev_compile "$M" "trivial.$s" "$HERE/trivial.mlb" -default-type int64 -debug-runtime true || exit 1
done
for s in $SIDES; do
  for i in $(seq 1 "$RUNS"); do
    ev_run "trivial, debug runtime, $s, procs 2" '^a[|]b  procs=2$' "$EV_O/bin/trivial.$s" @mpl procs 2 -- a b
  done
  case $s in
    before) ev_row "trivial, debug runtime, $s, procs 2" "killed over the cap: the start-up memset touches 8 GB (Linux: 2,025-2,093 MB when a 2 GB watchdog killed it)" ;;
    *) ev_row "trivial, debug runtime, $s, procs 2" "right, a few MB (Linux and macOS: about 3 MB)" ;;
  esac
  ev_note "$s: peak memory per run (MB): $(awk -F'\t' -v r="trivial, debug runtime, $s, procs 2" '$1 == r { printf "%s%s", (n++ ? ", " : ""), $5 }' "$EV_O/runs.tsv")."
done
ev_note "\`trivial a b\` compiled with \`-debug-runtime true\`, run at \`@mpl procs 2\`, $RUNS runs per side, under a ${EV_MEM_MB} MB cap on the process tree (sampled every ${EV_POLL} s). Right: exit 0 and the arguments printed."
ev_finish
