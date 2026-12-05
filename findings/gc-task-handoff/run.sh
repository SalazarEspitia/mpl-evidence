#!/usr/bin/env bash
# The GC task handed to the scheduler thread without pinning it (upstream PR 248, issue 236). The pair as merged:
# upstream main before the PR (194301ef5, "before") and the PR's merge commit (f1d78f463, "after"), and upstream
# main ("main"; the weekly watch puts upstream main's head there).
#   pins     gc-task-pins.sml (many small parallel computations from sequential top-level code, issue 236's
#            pattern) at procs 1 with min-cc-size 512K and the cc-collection log: the program's result, then the
#            concurrent collections and what is still pinned after the last one's filter
#   paregex  (not in the default) issue 236's own program, Forthoney/paregex at the commit the issue names, with
#            the issue's pattern at procs 1: needs PAREGEX_DIR (a checkout) or the network to clone it
# Usage: ./run.sh    Settings: PARTS ("pins"; add "paregex"), SIDES ("before after main"; "main" alone is the
# watch's), RUNS (2 per row), PAREGEX_DIR, MPL_UP_1943, MPL_UP_F1D7, MPL_MAIN (existing compilers), and those of
# common/lib.sh.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
PARTS=${PARTS:-pins}
for p in $PARTS; do case $p in pins|paregex) ;; *) ev_say "unknown part $p (pins, paregex)"; exit 2 ;; esac; done
part() { case " $PARTS " in *" $1 "*) return 0 ;; esac; return 1; }
SIDES=${SIDES:-before after main}
RUNS=${RUNS:-2}
PAREGEX_COMMIT=71809eebad6e5e202b4d95c1f83533cf4f537a73
build_of() { case $1 in before) echo up-1943 ;; after) echo up-f1d7 ;; main) echo main ;; *) return 1 ;; esac; }

ev_init gc-task-handoff "The GC task handed over without pinning (upstream PR 248, issue 236): before and after the merge, and main"

if part paregex; then
  PAREGEX_DIR=${PAREGEX_DIR:-$EV_BUILDS/.ext/paregex}
  if ! git -C "$PAREGEX_DIR" cat-file -e "$PAREGEX_COMMIT^{commit}" 2>/dev/null; then
    mkdir -p "$(dirname "$PAREGEX_DIR")"
    [ -d "$PAREGEX_DIR/.git" ] || git clone -q https://github.com/Forthoney/paregex.git "$PAREGEX_DIR" \
      || { ev_say "can't clone paregex"; exit 1; }
  fi
  PG_SRC=$EV_O/paregex-src; rm -rf "$PG_SRC"; mkdir -p "$PG_SRC"
  git -C "$PAREGEX_DIR" archive "$PAREGEX_COMMIT" | tar -x -C "$PG_SRC" || { ev_say "paregex $PAREGEX_COMMIT not found"; exit 1; }
fi
for s in $SIDES; do
  b=$(build_of "$s") || { ev_say "unknown side $s (before, after, main)"; exit 2; }
  M=$(ev_mpl "$b") || exit 1
  if part pins; then ev_compile "$M" "gc-task-pins.$s" "$HERE/gc-task-pins.mlb" -default-type int64 || exit 1; fi
  if part paregex; then ev_compile "$M" "paregex.$s" "$PG_SRC/regex.mlb" -default-type int64 -default-type word64 || exit 1; fi
done

# cc_counts LOG: "CGCS PINNED", the concurrent collections logged and the count left pinned after the last one
cc_counts() {
  local c p
  c=$(grep -c 'num pinned after filter' "$1" 2>/dev/null); c=${c:-0}
  p=$(grep -o 'num pinned after filter: [0-9]*' "$1" 2>/dev/null | tail -1 | awk '{ print $NF }')
  echo "$c ${p:--}"
}
expect_pins() {
  case $1 in
    before) echo "one GC task left pinned per concurrent collection (Linux: 1,704-1,920 after the last; macOS: 7,150-14,077)" ;;
    *) echo "0 pinned after every concurrent collection" ;;
  esac
}

if part pins; then
  for s in $SIDES; do
    ccs=""; pins=""
    for i in $(seq 1 "$RUNS"); do
      log=$EV_O/runs/gc-task-pins.$s.$i.cc.log; rm -f "$log"
      ev_run "gc-task-pins, $s" '^ok$' "$EV_O/bin/gc-task-pins.$s" @mpl procs 1 min-cc-size 512K log-level cc-collection:info log-file "$log" -- 20000
      set -- $(cc_counts "$log"); ccs="$ccs $1"; pins="$pins $2"
    done
    ev_row "gc-task-pins, $s" "right (prints ok)"
    ev_row_text "gc-task-pins, $s: pinned after the last collection" "concurrent collections per run:$ccs; pinned after the last:$pins" "$(expect_pins "$s")"
  done
  ev_note "pins: \`gc-task-pins 20000\` at \`@mpl procs 1 min-cc-size 512K log-level cc-collection:info\`, $RUNS runs per side; the counts come from the log's \`num pinned after filter\` lines (one per concurrent collection). min-cc-size 512K because at the default 1M this program starts only a few concurrent collections and the leak barely shows (repro/run.sh's note)."
fi

if part paregex; then
  PAT='((ab(be|ke*)?){2058})+ag|(abek3k*){2857}|(alabama|wisconsin|hello|rhodeisland){2500}'
  for s in $SIDES; do
    ccs=""; pins=""
    for i in $(seq 1 "$RUNS"); do
      log=$EV_O/runs/paregex.$s.$i.cc.log; rm -f "$log"
      ev_run "paregex, $s, procs 1" 'microsecs' "$EV_O/bin/paregex.$s" @mpl procs 1 log-level cc-collection:info log-file "$log" -- "$PAT"
      set -- $(cc_counts "$log"); ccs="$ccs $1"; pins="$pins $2"
    done
    ev_row "paregex, $s, procs 1" "right"
    ev_row_text "paregex, $s, procs 1: pinned after the last collection" "concurrent collections per run:$ccs; pinned after the last:$pins" "$(expect_pins "$s" | sed 's/ (Linux.*//')"
  done
  ev_note "paregex: Forthoney/paregex at ${PAREGEX_COMMIT:0:9} (issue 236's commit), compiled with \`-default-type int64 -default-type word64\`, run with the issue's pattern at procs 1, $RUNS runs per side."
fi
ev_finish
