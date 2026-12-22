#!/usr/bin/env bash
# TEMPORARY (branch tmp-pr79hang, not for merging): is the `same` debug "hang" a heartbeat stall? On the Mac the
# same program stalls on the debug runtime, with the ccjoin probe on, once the scheduler's heartbeat
# (@mpl heartbeat-us, default 500) is short for the machine, and never on the release runtime or without the probe
# (mpl-gc tests/pr79-hang-20261221/NOTE.md). Here on Linux: the same runs at a long interval (pr79hb-1 and -2: 5000 us,
# where the hangs seen at 500 us, 4 in 1,250 runs, should go away) and at short ones (pr79hb-3: 250 us; pr79hb-4:
# 100 us, where they should be common). Build ring2-main: upstream main d605859d8 + the ccjoin probe + the chunk-ring
# detector with counters (fork branch probe-chunk-ring 668be07d1); a right run prints "chunk-ring: walks N chunks N
# longest N handler-entries N" at exit. A run still going at HANG_S is a stall; the first 3 per folder are dumped.
# Usage: ./run.sh    Settings: RUNS, HB (heartbeat-us), PROCS (4), N (1000), D (6), K (20000), HOLD_MS (3000),
# HANG_S (60).
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
NAME=$(basename "$HERE")
case $NAME in
  *-1|*-2) HB_D=5000; RUNS_D=350 ;;
  *-3)     HB_D=250;  RUNS_D=70 ;;
  *)       HB_D=100;  RUNS_D=60 ;;
esac
HB=${HB:-$HB_D}; RUNS=${RUNS:-$RUNS_D}
PROCS=${PROCS:-4}; N=${N:-1000}; D=${D:-6}; K=${K:-20000}; HOLD_MS=${HOLD_MS:-3000}
HANG_S=${HANG_S:-60}
SRC=$HERE/../../findings/cc-rootlist-entangled
ROW="same: debug, probe on, heartbeat $HB us"

ev_init "$NAME" "Is the same-mode debug hang a heartbeat stall? Debug runtime, the ccjoin probe on, heartbeat-us $HB"

# gdb for the dumps (Linux runners: install it if missing; never fails the run)
if [ "$(uname -s)" = Linux ] && ! command -v gdb >/dev/null 2>&1; then
  { sudo -n apt-get update -qq && sudo -n apt-get install -y -qq gdb; } > "$EV_O/gdb-install.log" 2>&1 \
    || ev_say "gdb not installed (see gdb-install.log); hangs get thread states only"
fi
GDB_OK=0; command -v gdb >/dev/null 2>&1 && GDB_OK=1

# ev_on_hang PID OUT: called by ev_exec before a hung run is killed
NDUMP=0
ev_on_hang() {
  local top=$1 out=$2 f=$2.hang.txt p q
  NDUMP=$((NDUMP + 1)); [ "$NDUMP" -le 3 ] || return 0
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
    if [ "$(uname -s)" = Linux ] && [ "$GDB_OK" = 1 ]; then
      echo "--- gdb"
      timeout 120 sudo -n gdb -p "$p" -batch -ex "set pagination off" -ex "info threads" -ex "thread apply all bt" 2>&1
    elif command -v sample >/dev/null 2>&1; then
      echo "--- sample (macOS)"; sample "$p" 2 2>&1 | head -200
    else
      echo "--- no gdb or sample: thread states only"
    fi
  } > "$f" 2>&1
}

M=$(ev_mpl ring2-main) || exit 1
ev_compile "$M" ccjoin.ring2 "$SRC/ccjoin.mlb" -debug-runtime true || exit 1

for i in $(seq 1 "$RUNS"); do
  EV_ENV="MPL_CCJ_HOLD_MS=$HOLD_MS MPL_CCJ_DEPTH=1" EV_TLIMIT=$HANG_S \
    ev_run "$ROW" ' wrong 0( |$)' "$EV_O/bin/ccjoin.ring2" @mpl procs "$PROCS" heartbeat-us "$HB" -- same "$N" "$D" "$K"
done

# the counters of the runs that ended: median of each
cnt=$(cat "$EV_O"/runs/*.txt 2>/dev/null | grep -a 'chunk-ring: walks' | awk '
  { w[NR] = $3; c[NR] = $5; l[NR] = $7; h[NR] = $9 }
  function med(a, n,   i, j, t) { for (i = 1; i <= n; i++) for (j = i + 1; j <= n; j++) if (a[j] < a[i]) { t = a[i]; a[i] = a[j]; a[j] = t }; return a[int((n + 1) / 2)] }
  END { if (NR == 0) print "none"; else printf "%d runs: walks %d, chunks %d, longest %d, handler entries %d", NR, med(w, NR), med(c, NR), med(l, NR), med(h, NR) }')
nr=$(cat "$EV_O"/runs/*.txt 2>/dev/null | grep -a -c "chunk-ring: RING" || true)
: > "$EV_O/hangs.txt"
for f in "$EV_O"/runs/*.hang.txt; do
  [ -r "$f" ] || continue
  { echo "== ${f#$EV_O/}"
    grep -a -E '^(process|---)|^[0-9]+ [A-Z] ' "$f" | head -40
    awk '/^Thread [0-9]+ \(/ { th = $0; n = 0; print th; next } /^#[0-9]+ / && n < 8 { print "   " $0; n++ }' "$f"
    echo; } >> "$EV_O/hangs.txt"
done

ev_row "$ROW" "at 5000 us: right in every run; at 250 and 100 us: stalls"
ev_row_text "counters, median of the runs that ended" "$cnt" "-"
ev_row_text "rings reported" "$nr" "-"
ev_note "\`ccjoin same $N $D $K\`, debug runtime, \`@mpl procs $PROCS heartbeat-us $HB\`, MPL_CCJ_DEPTH=1, MPL_CCJ_HOLD_MS=$HOLD_MS; $RUNS runs; a run still going at $HANG_S s is a stall (killed; the first 3 dumped, out/hangs.txt)."
ev_note "Build (TEMPORARY, branch tmp-pr79hang): ring2-main = upstream d605859d8 + the probe probe-cc-join 2956b8626 + probe-chunk-ring 668be07d1 (the detector and its counters)."
ev_finish
