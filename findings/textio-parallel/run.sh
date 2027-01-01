#!/usr/bin/env bash
# Issue 318: programs that open and close TextIO streams in parallel tasks crash or lose output. All on upstream main.
#   write, read   streams-par: 64 tasks, each with a file and a stream of its own (the issue's program); posix, the control: no stream
#   lock, outside streams-opt: a lock around each open and close; all opens and closes outside the parallel part
#   forced        the order that breaks the list of open streams, set with flags; and its control
#   lost output   lostopen: 200 tasks leave a stream open for the exit to flush
#   messager, atexit   the same gap through two other lists of the basis: MLton.Exn.addExnMessager's and OS.Process.atExit's
#   memory        leak: a sequential program that opens and closes N streams, one at a time
# Usage: ./run.sh    Settings: RUNS (10 per row), DRUNS (3: the debug runtime), PROCS ("4 8"; 4 under 8 cores), and common/lib.sh's.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
RUNS=${RUNS:-10}; DRUNS=${DRUNS:-3}
if [ -z "${PROCS:-}" ]; then if [ "$(ev_cores)" -ge 8 ]; then PROCS="4 8"; else PROCS=4; fi; fi
EV_TLIMIT=60
ev_init textio-parallel "TextIO streams opened and closed by parallel tasks: crashes, lost output and memory on upstream main"
m=$(ev_mpl up-45d6) || exit 1
for p in streams-par streams-opt forced lostopen leak messager atexit; do ev_compile "$m" "$p" "$HERE/$p.mlb" || exit 1; done
ev_compile "$m" streams-par.dbg "$HERE/streams-par.mlb" -debug true || exit 1
B=$EV_O/bin; C=$HERE/check.sh
for i in $(seq 1 "$RUNS"); do
  for p in $PROCS; do
    for k in write read posix; do ev_run "$k, procs $p" '^all right$' "$C" lines $k "$B/streams-par" @mpl procs $p --; done
    for k in lock outside; do ev_run "$k, procs $p" '^all right$' "$C" lines $k "$B/streams-opt" @mpl procs $p --; done
    ev_run "lost output, procs $p" '^all right$' "$C" lostopen - "$B/lostopen" @mpl procs $p --
  done
  ev_run "write, procs 1" '^all right$' "$C" lines write "$B/streams-par" @mpl procs 1 --
  ev_run "lost output, procs 1" '^all right$' "$C" lostopen - "$B/lostopen" @mpl procs 1 --
  ev_run "forced order, procs 4" '^all right$' "$C" forced bad "$B/forced" @mpl procs 4 --
  ev_run "forced order, control, procs 4" '^all right$' "$C" forced ok "$B/forced" @mpl procs 4 --
  ev_run "addExnMessager's list, procs 4" '^kept 50$' "$B/messager" @mpl procs 4 -- 50
  ev_run "atExit's list, procs 4" '^the write was kept$' "$B/atexit" @mpl procs 4 --
done
for i in $(seq 1 "$DRUNS"); do for k in write read; do
  ev_run "$k, debug runtime, procs 4" '^all right$' "$C" lines $k "$B/streams-par.dbg" @mpl procs 4 --
done; done
for k in write read; do for p in $PROCS; do ev_row "$k, procs $p" "crashes, or hangs until the time limit"; done; done
for k in write read; do ev_row "$k, debug runtime, procs 4" "a failed assertion or a crash"; done
ev_row "write, procs 1" "right"
for p in $PROCS; do ev_row "posix, procs $p" "right"; done
for p in $PROCS; do ev_row "lock, procs $p" "crashes: a lock doesn't help"; done
for p in $PROCS; do ev_row "outside, procs $p" "right"; done
ev_row "forced order, procs 4" "crashes in many runs"; ev_row "forced order, control, procs 4" "right"
for p in $PROCS; do ev_row "lost output, procs $p" "exit code 0 with empty files in some runs (it depends on timing)"; done
ev_row "lost output, procs 1" "right"
for k in addExnMessager atExit; do ev_row "$k's list, procs 4" "writes are lost, with exit code 0"; done
for k in out in posix; do
  for n in 1000 60000; do ev_exec "$EV_O/runs/leak.$k.$n.txt" "$B/leak" @mpl procs 1 -- $k $n; eval "m_$n=$EV_PEAK_MB; s_$n=$EV_RC"; done
  # shellcheck disable=SC2154
  g=no; [ "$m_60000" -gt $((m_1000 + 64)) ] && g=yes
  # shellcheck disable=SC2154
  ev_row_text "memory, $k, procs 1" "$m_1000 MB after 1,000 opens, $m_60000 MB after 60,000 (exit codes $s_1000 and $s_60000); grows by more than 64 MB: $g" "$([ $k = posix ] && echo "doesn't grow" || echo grows)"
done
ev_note "One build, upstream main 45d66a4e0. $RUNS runs per row ($DRUNS on the debug runtime). A run is right when the program exits with 0 and every file is as it should be (check.sh)."
ev_finish
