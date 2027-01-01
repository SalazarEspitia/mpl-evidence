#!/usr/bin/env bash
# TEMPORARY (branch tmp-st10, not for merging). split.sh FOLDER prog|ex|suite [s1|s2|both]: the optional passes splitTypes1 and splitTypes2, on
# upstream main 330541cb9 + fork PR 10 (st), and the same with cand-split-cfunction (cfn). Every compile has -type-check true.
#   prog   the 15 programs of findings/splittypes-cas and the fork-join ones here, with the passes off, each alone and both, on st and cfn
#   ex     MPL's 13 examples on cfn: each setting against the passes off
#   suite  MLton's regression suite on cfn: one setting against the passes off
set -u
HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
. "$HERE/../../common/lib.sh"
NAME=$1; MODE=$2; SET=${3:-}; BAD=0; B=${4:-cfn}
flags() {
  case $1 in
    off) echo "-type-check true" ;;
    s1) echo "-type-check true -enable-pass splitTypes1" ;;
    s2) echo "-type-check true -enable-pass splitTypes2" ;;
    both) echo "-type-check true -enable-pass splitTypes1 -enable-pass splitTypes2" ;;
  esac
}
ev_init "$NAME" "splitTypes on programs that load the scheduler: $MODE $SET"

compile() { # compile MPL OUT MLB FLAGS: OUT.ok when it compiles
  # shellcheck disable=SC2086
  (cd "$(dirname "$3")" && timeout 300 "$1" $4 -output "$2" "$(basename "$3")") > "$2.log" 2>&1 && touch "$2.ok"
}
rec() { printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$1" "$2" 0 "$3" 0 0 >> "$EV_O/runs.tsv"; [ "$2" = right ] || ev_say "  $1: $2 ($3)"; }

prog() {
  local W=$EV_O/work b m k f n g ref got rc why p row
  mkdir -p "$W"
  for b in $BUILDS; do
    m=$(ev_mpl $b) || exit 1
    for f in "$EV_ROOT"/findings/splittypes-cas/*.mlb "$HERE"/*.mlb; do
      for k in off s1 s2 both; do
        while [ "$(jobs -rp | wc -l)" -ge 4 ]; do wait -n; done
        compile "$m" "$W/$b.$k.$(basename "$f" .mlb)" "$f" "$(flags $k)" &
      done
    done
    wait
    for f in "$EV_ROOT"/findings/splittypes-cas/*.mlb "$HERE"/*.mlb; do
      n=$(basename "$f" .mlb); g="CAS programs"; case $f in "$HERE"/*) g="fork-join programs" ;; esac
      for p in 1 4; do
        ref=$(timeout -s KILL 60 "$W/$b.off.$n" @mpl procs $p -- 2>&1)
        for k in off s1 s2 both; do
          row="$g, $k: $b"
          if [ ! -e "$W/$b.$k.$n.ok" ]; then
            why=$(grep -a -o -E 'bug found in.*|[A-Za-z_0-9]+ has no .*|TypeError.*|Fail: .*' "$W/$b.$k.$n.log" | tail -1 | sed 's/L_[0-9]*/L/' | cut -c1-90)
            rec "$row" crashed "compile fails: ${why:-see the log}"; continue
          fi
          got=$(timeout -s KILL 60 "$W/$b.$k.$n" @mpl procs $p -- 2>&1); rc=$?
          if [ $rc != 0 ]; then rec "$row" crashed "$n: exit $rc"
          elif [ "$got" = "$ref" ] && [ -n "$got" ]; then rec "$row" right ""
          else rec "$row" wrong "$n"; fi
        done
      done
    done
  done
  for g in "CAS programs" "fork-join programs"; do
    for k in off s1 s2 both; do for b in $BUILDS; do ev_row "$g, $k: $b" "-"; done; done
  done
}

wrapper() { # wrapper MPL SETTING: a compiler that adds the setting's flags
  mkdir -p "$EV_O/w/$2/bin"
  printf '#!/bin/sh\nexec "%s" %s "$@"\n' "$1" "$(flags "$2")" > "$EV_O/w/$2/bin/mpl"; chmod +x "$EV_O/w/$2/bin/mpl"
  echo "$EV_O/w/$2/bin/mpl"
}
against() { # against LABEL TOOL SETTING: compare its run with off's
  local c rc r
  c=$("$EV_ROOT/common/$2.sh" compare "$EV_O/$2/off" "$EV_O/$2/$3" 2>&1); rc=$?
  case $rc in 0) r="identical" ;; 3) r="different: $(echo "$c" | sed 1d | tr '\n' ';' | cut -c1-900)" ;; *) r="the comparison failed (exit $rc)"; BAD=1 ;; esac
  ev_row_text "$1, $3 against off" "$r; $3: $(grep -c PASS "$EV_O/$2/$3/results.txt") lines with PASS, off: $(grep -c PASS "$EV_O/$2/off/results.txt")" "identical"
}

case $MODE in
  prog) prog ;;
  ex)
    m=$(ev_mpl $B) || exit 1; s=$(cd "$(dirname "$m")/.." && pwd)/src/examples
    for k in off s1 s2 both; do
      EX_SRC=$s EX_FLAVOURS=rel "$EV_ROOT/common/examples.sh" run "$(wrapper "$m" $k)" "$EV_O/examples/$k" > "$EV_O/runs/ex-$k.log" 2>&1
      [ -s "$EV_O/examples/$k/results.txt" ] || { tail -20 "$EV_O/runs/ex-$k.log" >&2; BAD=1; }
    done
    for k in s1 s2 both; do against examples examples $k; done ;;
  size) # code size (text) of MPL's examples with both passes on, by build, and with the passes off
    for b in $BUILDS; do
      m=$(ev_mpl $b) || exit 1; s=$(cd "$(dirname "$m")/.." && pwd)/src/examples
      for k in off both; do
        d=$EV_O/size/$b.$k; mkdir -p "$d"
        for f in "$s"/src/*/sources.mlb; do
          while [ "$(jobs -rp | wc -l)" -ge 4 ]; do wait -n; done
          compile "$m" "$d/$(basename "$(dirname "$f")")" "$f" "$(flags $k) -default-type int64 -default-type word64" &
        done; wait
        t=0; n=0; for f in "$d"/*.ok; do t=$((t + $(size "${f%.ok}" | awk 'NR==2 { print $1 }'))); n=$((n+1)); done
        ev_row_text "code of the examples, passes $k: $b" "$n programs, $t bytes" "-"
        (cd "$d" && for f in *.ok; do echo "SIZE $b $k ${f%.ok} $(size "${f%.ok}" | awk 'NR==2 { print $1, $2 }')"; done)
      done
    done ;;
  suite)
    for k in off "$SET"; do
      REG_FLAGS=$(flags "$k") "$EV_ROOT/common/regsuite.sh" run $B "$EV_O/regsuite/$k" > "$EV_O/runs/suite-$k.log" 2>&1
      [ -s "$EV_O/regsuite/$k/results.txt" ] || { tail -20 "$EV_O/runs/suite-$k.log" >&2; BAD=1; }
    done
    against "regression suite" regsuite "$SET" ;;
  *) echo "unknown mode: $MODE" >&2; exit 2 ;;
esac
ev_finish
exit $BAD
