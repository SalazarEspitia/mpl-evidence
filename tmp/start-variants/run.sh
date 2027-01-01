#!/usr/bin/env bash
# TEMPORARY (branch tmp-start40, not for merging). Does main hang at start-up whenever the start flag and the count are in two cache lines, with the
# release runtime too? And do fork PR 40, its first commit alone, and a count that starts at 1 each stop it? Main's compiler with its runtime rebuilt
# from variant.py's processor.c. Also: where the two variables are in MPL's examples.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
RUNS=${RUNS:-2000}; BAD=0
UP=330541cb91e1e3aed2499f6619ac0942d126f7b1
V="apart apart-pr apart-flag apart-one"
ev_init start-variants "Starts that hang, with the start flag and the count in two cache lines: main, fork PR 40 and two smaller changes"
LINE=64; MAKE=make; [ "$(uname -s)" = Darwin ] && { LINE=128; command -v gmake > /dev/null || brew install -q make; MAKE="gmake WITH_GMP_DIR=$(brew --prefix gmp)"; }
[ "$(uname -s)" = Darwin ] || command -v gdb > /dev/null || { sudo apt-get update -q > /dev/null 2>&1; sudo apt-get install -y -q gdb > /dev/null 2>&1; }
main=$(ev_mpl main) || exit 1
M=$(cd "$(dirname "$main")/.." && pwd); S=$EV_O/src; B=$EV_O/bin
layout() { # layout NAME BINARY
  local x y l
  x=$(nm "$2" | awk '$3 ~ /^_?Proc_beginInit$/ { print $1 }'); y=$(nm "$2" | awk '$3 ~ /^_?Proc_initializedCount$/ { print $1 }')
  [ -n "$x" ] && [ -n "$y" ] || { ev_say "LAYOUT $1: not in the symbol table"; return; }
  if [ $((0x$x / LINE)) = $((0x$y / LINE)) ]; then l=one; else l=two; fi
  ev_say "LAYOUT $1: flag $x, count $y, $l cache line(s) of $LINE"
}
mkdir -p "$S" && git -C "$S" init -q && git -C "$S" fetch -q --depth 1 https://github.com/MPLLang/mpl "$UP" && git -C "$S" checkout -q FETCH_HEAD || exit 1
cp "$S/runtime/gc/processor.c" "$EV_O/processor.orig.c"
mkdir -p "$S/build"; cp -R "$M/." "$S/build/"; rm -rf "$S/build/src"
(cd "$S/runtime" && $MAKE gdtoa/README) > "$EV_O/runtime.log" 2>&1
for v in $V; do
  python3 "$HERE/variant.py" "$v" "$EV_O/processor.orig.c" "$S/runtime/gc/processor.c" || exit 1
  (cd "$S" && $MAKE -j4 runtime) >> "$EV_O/runtime.log" 2>&1 || { tail -30 "$EV_O/runtime.log" >&2; exit 1; }
  cp -R "$S/build" "$EV_O/mpl-$v"
  for p in empty start; do
    ev_compile "$EV_O/mpl-$v/bin/mpl" "$p.$v" "$HERE/$p.mlb" || exit 1
    ev_compile "$EV_O/mpl-$v/bin/mpl" "$p.$v-dbg" "$HERE/$p.mlb" -debug-runtime true || exit 1
    layout "$p.$v" "$B/$p.$v"; layout "$p.$v-dbg" "$B/$p.$v-dbg"
  done
  ev_say "CODE $v: $(objdump -d "$B/start.$v" | awk '/^[0-9a-f]+ <_?Proc_(wait|signal|is)/ { on = 1 } /^$/ { on = 0 } on' | grep -o -w -E 'ldarb?|stlrb?' | sort | uniq -c | tr '\n' ' ')"
done
for f in "$M"/src/examples/src/*/*.mlb; do
  n=$(basename "$(dirname "$f")")
  for k in rel dbg; do
    x=(); [ $k = dbg ] && x=(-debug-runtime true)
    (cd "$(dirname "$f")" && "$main" ${x[@]+"${x[@]}"} -output "$B/ex.$n.$k" "$(basename "$f")") > "$B/ex.$n.$k.log" 2>&1 && layout "example $n, $k" "$B/ex.$n.$k" || ev_say "no build: $n $k"
  done
done
a=()
for v in $V; do
  for p in empty start; do a+=("$p, debug, procs 2: $v" "$B/$p.$v-dbg" 2 "$p, release, procs 2: $v" "$B/$p.$v" 2); done
  a+=("start, release, procs 4: $v" "$B/start.$v" 4)
done
R=$V
if [ "$(uname -s)" = Darwin ]; then   # main as it is built, too (on Linux: start-hang)
  for p in empty start; do
    ev_compile "$main" "$p.main" "$HERE/$p.mlb" || exit 1
    ev_compile "$main" "$p.main-dbg" "$HERE/$p.mlb" -debug-runtime true || exit 1
    layout "$p.main" "$B/$p.main"; layout "$p.main-dbg" "$B/$p.main-dbg"
    a+=("$p, debug, procs 2: main" "$B/$p.main-dbg" 2 "$p, release, procs 2: main" "$B/$p.main" 2)
  done
  a+=("start, release, procs 4: main" "$B/start.main" 4); R="main $V"
fi
python3 "$HERE/starts.py" "$RUNS" 4 "$EV_O/runs.tsv" 46368 "${a[@]}"
for r in "empty, debug, procs 2" "empty, release, procs 2" "start, debug, procs 2" "start, release, procs 2" "start, release, procs 4"; do
  for v in $R; do ev_row "$r: $v" "-"; done
done
ev_finish
exit $BAD
