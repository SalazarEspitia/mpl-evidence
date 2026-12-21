#!/usr/bin/env bash
# TEMPORARY (branch tmp-pr79hang, not for merging): where the chunk-list ring of the `same` debug hang comes from.
# The hang (aarch64, about 1 run in 100 on both upstream main and fork PR 79) is a thread spinning in
# HM_assertChunkListInvariants: a heap's chunk list whose links make a ring. Build ring-main: the ccjoin probe and
# the chunk-ring detector (fork branch probe-chunk-ring cea0dbcc2) on upstream main d605859d8. The detector (debug
# runtime only) logs every chunk-list splice with its thread and callers, and when the invariant walk finds a ring
# it prints "chunk-ring: RING", the ring, the logged splices that touched it and its own stack, then aborts. This
# script resolves the printed addresses with addr2line into rings.txt. Folders pr79ring-1 to -3 run with the probe on
# (MPL_CCJ_DEPTH=1, as the hang runs); pr79ring-4 with it off. A run still going at HANG_S is dumped as before.
# Usage: ./run.sh    Settings: RUNS (350), PROCS (4), N (1000), D (6), K (20000), HOLD_MS (3000), HANG_S (180).
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
NAME=$(basename "$HERE")
RUNS=${RUNS:-350}; PROCS=${PROCS:-4}; N=${N:-1000}; D=${D:-6}; K=${K:-20000}; HOLD_MS=${HOLD_MS:-3000}
HANG_S=${HANG_S:-180}
SRC=$HERE/../../findings/cc-rootlist-entangled
case $NAME in *-4) PROBE=off; ROW="same: ring, probe off" ;; *) PROBE=on; ROW="same: ring, probe on" ;; esac

ev_init "$NAME" "Where the same-mode chunk-list ring comes from: upstream main d605859d8 with the ccjoin probe and a chunk-ring detector, probe $PROBE"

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

M=$(ev_mpl ring-main) || exit 1
ev_compile "$M" ccjoin.ring "$SRC/ccjoin.mlb" -debug-runtime true || exit 1

for i in $(seq 1 "$RUNS"); do
  if [ "$PROBE" = on ]; then env="MPL_CCJ_HOLD_MS=$HOLD_MS MPL_CCJ_DEPTH=1"; else env=""; fi
  EV_ENV="$env" EV_TLIMIT=$HANG_S \
    ev_run "$ROW" ' wrong 0( |$)' "$EV_O/bin/ccjoin.ring" @mpl procs "$PROCS" -- same "$N" "$D" "$K"
done

# rings.txt: each run with a ring report, its addresses resolved (offsets from the binary's load base)
: > "$EV_O/rings.txt"
nr=0
for f in "$EV_O"/runs/*.txt; do
  case $f in *.hang.txt) continue ;; esac
  grep -a -q "chunk-ring: RING" "$f" || continue
  nr=$((nr + 1))
  { echo "== ${f#$EV_O/}"
    grep -a "chunk-ring" "$f" | head -500 | while IFS= read -r line; do
      echo "$line"
      offs=$(printf '%s\n' "$line" | grep -o '(+0x[0-9a-f]*' | tr -d '(+' | tr '\n' ' ')
      [ -n "$offs" ] && command -v addr2line >/dev/null 2>&1 \
        && addr2line -f -i -p -e "$EV_O/bin/ccjoin.ring" $offs 2>/dev/null | sed 's/^/      /'
    done
    echo; } >> "$EV_O/rings.txt"
done
nf=$(cat "$EV_O"/runs/*.txt 2>/dev/null | grep -a -c "chunk-ring: FLAG" || true)
: > "$EV_O/hangs.txt"
for f in "$EV_O"/runs/*.hang.txt; do
  [ -r "$f" ] || continue
  { echo "== ${f#$EV_O/}"
    grep -a -E '^(process|---)|^[0-9]+ [A-Z] ' "$f" | head -40
    awk '/^Thread [0-9]+ \(/ { th = $0; n = 0; print th; next } /^#[0-9]+ / && n < 8 { print "   " $0; n++ }' "$f"
    echo; } >> "$EV_O/hangs.txt"
done
nh=$(grep -c '^== ' "$EV_O/hangs.txt")

ev_row "$ROW" "right in every run but a rare ring (reported, then abort)"
ev_row_text "rings reported" "$nr (out/rings.txt)" "-"
ev_row_text "splice flags" "$nf lines" "-"
ev_row_text "hangs with a dump" "$nh (out/hangs.txt)" "-"
ev_note "\`ccjoin same $N $D $K\`, debug runtime, \`@mpl procs $PROCS\`, probe $PROBE (MPL_CCJ_DEPTH=1, MPL_CCJ_HOLD_MS=$HOLD_MS when on); $RUNS runs; hung at $HANG_S s."
ev_note "Build (TEMPORARY, branch tmp-pr79hang): ring-main = upstream d605859d8 + the probe probe-cc-join 2956b8626 + the detector probe-chunk-ring cea0dbcc2."
ev_finish
