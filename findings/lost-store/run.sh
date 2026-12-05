#!/usr/bin/env bash
# A local collection's write-back undoes a store another task made into an entangled array: in markAndAdd, the
# collection reads a field, copies its target and writes the new address back with a plain store, so a store
# between the read and the write-back is lost. Fork PR 43 writes back with a compare-and-swap against the value
# read. Upstream main 300aaf276 against the fork PR's head, one file apart in the runtime.
#   lost   lost.sml (20 rounds of 45,000 stores each), release runtime, main and the fix alternating
#   debug  the same with -debug-runtime true
# Usage: ./run.sh    Settings: PARTS ("lost debug"), SIDES ("main fix"; "main" alone is the watch's), RUNS (3 per
# row), ROUNDS (20), PROCS (4; 3 under 4 cores), MAIN_BUILD (up-300a; the watch sets main), MPL_UP_300A, MPL_LCW,
# MPL_MAIN (existing compilers), and those of common/lib.sh.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
PARTS=${PARTS:-lost debug}
part() { case " $PARTS " in *" $1 "*) return 0 ;; esac; return 1; }
for p in $PARTS; do case $p in lost|debug) ;; *) ev_say "unknown part $p (lost, debug)"; exit 2 ;; esac; done
SIDES=${SIDES:-main fix}
RUNS=${RUNS:-3}; ROUNDS=${ROUNDS:-20}
MAIN_BUILD=${MAIN_BUILD:-up-300a}
if [ -z "${PROCS:-}" ]; then if [ "$(ev_cores)" -ge 4 ]; then PROCS=4; else PROCS=3; fi; fi
EV_TLIMIT=${LOST_TLIMIT:-120}

ev_init lost-store "Stores lost to a local collection's write-back: upstream main against fork PR 43"
for b in $SIDES; do
  case $b in main) M=$(ev_mpl "$MAIN_BUILD") || exit 1 ;; fix) M=$(ev_mpl lcw) || exit 1 ;; *) ev_say "unknown side $b (main, fix)"; exit 2 ;; esac
  if part lost; then ev_compile "$M" "lost.$b" "$HERE/lost.mlb" || exit 1; fi
  if part debug; then ev_compile "$M" "lost.$b.dbg" "$HERE/lost.mlb" -debug-runtime true || exit 1; fi
done

case " $SIDES " in *" main "*" fix "*|*" fix "*" main "*) SIDES_TXT="main and the fix alternating" ;; *) SIDES_TXT="$SIDES only" ;; esac
# right: exit 0 and the last line "lost.sml: 0 of R rounds lost stores ok"
OK=' ok$'
for m in lost debug; do
  part "$m" || continue
  sfx=""; [ "$m" = debug ] && sfx=.dbg
  label=lost.sml; [ "$m" = debug ] && label="lost.sml debug runtime"
  for i in $(seq 1 "$RUNS"); do
    for b in $SIDES; do ev_run "$label, $b, procs $PROCS" "$OK" "$EV_O/bin/lost.$b$sfx" @mpl procs "$PROCS" -- "$ROUNDS"; done
  done
  case " $SIDES " in *" main "*) ev_row "$label, main, procs $PROCS" "wrong in every run: stores lost in most rounds (macOS procs 4: release 58 of 60 rounds, debug 60 of 60)" ;; esac
  case " $SIDES " in *" fix "*) ev_row "$label, fix, procs $PROCS" "all right (macOS procs 4: 0 of 60 rounds lost stores, release and debug)" ;; esac
done
ev_note "\`lost ROUNDS\`: per round, task Y makes an array of 45,000 slots that all hold one element Y allocated and publishes it; task W stores a fresh ref into every slot while Y keeps allocating, so Y's local collections run during W's stores. A slot that doesn't hold W's ref afterwards lost its store. Right: exit 0 and a last line ending \`ok\` (no round lost a store); wrong: exit 0 and \`WRONG\`, with \`round R: K stores lost\` for each bad round. $RUNS runs per row ($SIDES_TXT), procs $PROCS, default runtime settings. The loss depends on timing, so counts differ between machines."
ev_finish
