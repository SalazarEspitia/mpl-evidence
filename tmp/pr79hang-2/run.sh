#!/usr/bin/env bash
# TEMPORARY (branch tmp-pr79hang, not for merging): the rare hang of cc-rootlist-entangled's `same` mode on the debug
# runtime (aarch64: fork PR 79 2 of 35 runs, main 1 of 35, 2026-12-13/14; killed at 180 s with no output). Both
# builds on upstream main d605859d8, which now has #297 (fork PR 5) and #290, the fixes the debug runs needed:
#   main  hng-main: the probe probe-cc-join on d605859d8
#   pr79  hng-pr79: the probe + fork PR 79 (ae01cd0c9), through probe-cc-join-pr79's merge
# Each run: ccjoin same N D K, debug runtime, procs PROCS, MPL_CCJ_DEPTH=1 (as cc-rootlist-entangled's `same`); the
# builds alternate, the order swapped every round. A run still going at HANG_S is a hang: before it is killed,
# ev_on_hang saves each thread's state and CPU time twice, 2 s apart (spinning or blocked), and gdb's backtrace of
# every thread, in the run's output folder as ROW.N.txt.hang.txt; hangs.txt lists them with each thread's top frames.
# The same script runs in pr79hang-1 and pr79hang-2 (two jobs, each within the workflow's 90 minutes).
# Usage: ./run.sh    Settings: RUNS (50 per build), PROCS (4), N (1000), D (6), K (20000), HOLD_MS (3000),
# HANG_S (180), and those of common/lib.sh.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
NAME=$(basename "$HERE")
RUNS=${RUNS:-50}; PROCS=${PROCS:-4}; N=${N:-1000}; D=${D:-6}; K=${K:-20000}; HOLD_MS=${HOLD_MS:-3000}
HANG_S=${HANG_S:-180}
SRC=$HERE/../../findings/cc-rootlist-entangled

ev_init "$NAME" "The rare debug-runtime hang in cc-rootlist-entangled's same mode: upstream main d605859d8 against fork PR 79, with stack dumps"

# gdb for the dumps (Linux runners: install it if missing; never fails the run)
if [ "$(uname -s)" = Linux ] && ! command -v gdb >/dev/null 2>&1; then
  { sudo -n apt-get update -qq && sudo -n apt-get install -y -qq gdb; } > "$EV_O/gdb-install.log" 2>&1 \
    || ev_say "gdb not installed (see gdb-install.log); hangs get thread states only"
fi
GDB_OK=0; command -v gdb >/dev/null 2>&1 && GDB_OK=1

# ev_on_hang PID OUT: called by ev_exec before a hung run is killed
ev_on_hang() {
  local top=$1 out=$2 f=$2.hang.txt p q
  for q in $(ev__tree "$top"); do
    case "$(ps -o comm= -p "$q" 2>/dev/null)" in *ccjoin*) p=$q ;; esac
  done
  { echo "hung run: $out"; echo "process: ${p:-not found} (tree of $top: $(ev__tree "$top" | tr '\n' ' '))"
    [ -n "${p:-}" ] || return 0
    if [ -d "/proc/$p/task" ]; then
      for k in 1 2; do
        echo "--- threads, sample $k (tid state utime stime wchan)"
        for t in /proc/"$p"/task/*; do
          echo "$(basename "$t") $(awk '{ print $3, $14, $15 }' "$t/stat" 2>/dev/null) $(cat "$t/wchan" 2>/dev/null)"
        done
        [ "$k" = 1 ] && sleep 2
      done
    fi
    if [ "$GDB_OK" = 1 ]; then
      echo "--- gdb"
      if [ "$(uname -s)" = Linux ]; then
        timeout 120 sudo -n gdb -p "$p" -batch -ex "set pagination off" -ex "info threads" -ex "thread apply all bt" 2>&1
      else
        timeout 120 gdb -p "$p" -batch -ex "set pagination off" -ex "thread apply all bt" 2>&1
      fi
    elif command -v sample >/dev/null 2>&1; then
      echo "--- sample (macOS)"; sample "$p" 2 2>&1 | head -200
    fi
  } > "$f" 2>&1
}

for b in main pr79; do
  M=$(ev_mpl "hng-$b") || exit 1
  ev_compile "$M" "ccjoin.$b" "$SRC/ccjoin.mlb" -debug-runtime true || exit 1
done

for i in $(seq 1 "$RUNS"); do
  if [ $((i % 2)) = 1 ]; then order="main pr79"; else order="pr79 main"; fi
  for b in $order; do
    EV_ENV="MPL_CCJ_HOLD_MS=$HOLD_MS MPL_CCJ_DEPTH=1" EV_TLIMIT=$HANG_S \
      ev_run "same: $b" ' wrong 0( |$)' "$EV_O/bin/ccjoin.$b" @mpl procs "$PROCS" -- same "$N" "$D" "$K"
  done
done

# hangs.txt: each hung run with the first frames of each thread
: > "$EV_O/hangs.txt"
for f in "$EV_O"/runs/*.hang.txt; do
  [ -r "$f" ] || continue
  { echo "== ${f#$EV_O/}"
    grep -a -E '^(process|---)|^[0-9]+ [A-Z] ' "$f" | head -40
    awk '/^Thread [0-9]+ \(/ { th = $0; n = 0; print th; next } /^#[0-9]+ / && n < 6 { print "   " $0; n++ }' "$f"
    echo; } >> "$EV_O/hangs.txt"
done
nh=$(grep -c '^== ' "$EV_O/hangs.txt")

for b in main pr79; do
  ev_row "same: $b" "right in every run but a rare hang"
done
ev_row_text "hangs with a dump" "$nh (out/hangs.txt; each run's dump in out/runs/*.hang.txt)" "-"
ev_note "\`ccjoin same $N $D $K\`, debug runtime, \`@mpl procs $PROCS\`, MPL_CCJ_DEPTH=1, MPL_CCJ_HOLD_MS=$HOLD_MS; $RUNS runs per build, alternating; a run is killed as hung at $HANG_S s, after its threads' states and gdb's backtraces are saved."
ev_note "Builds (TEMPORARY, branch tmp-pr79hang): main = the probe probe-cc-join on upstream d605859d8 (hng-main); pr79 = the probe + fork PR 79 ae01cd0c9 on d605859d8 (hng-pr79)."
ev_finish
