#!/usr/bin/env bash
# The vibe-arm64 code generator drops a compare-and-swap whose result is unused: upstream main 45d66a4e0 against fork PR 86
# (fix-vibe-arm64-ignored-cas 198904085), with vibe-arm64 and with the C code generator as a control. arm64 only.
#   cas      the five-line example: right when it prints "1 1"
#   casall   ignored compare-and-swaps on refs and array elements at 14 types, that succeed and that fail, with other
#            values live across them and with objects that are then collected (its header); right when it ends "casall ok"
# Usage: ./run.sh    Settings: RUNS (2 per row), and those of common/lib.sh.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
RUNS=${RUNS:-2}
EV_TLIMIT=120
ev_init vibe-ignored-cas "vibe-arm64 leaves out a compare-and-swap whose result is unused: main against fork PR 86"
case $(uname -m) in arm64|aarch64) ;; *) echo "vibe-ignored-cas: vibe-arm64 needs an arm64 machine" >&2; exit 2 ;; esac
CC=(-cc-opt -Wno-error=incompatible-pointer-types)
build_of() { case $1 in main) echo up-45d6 ;; *) echo vcas-1989 ;; esac; }   # common/refs.sh
for b in main 86; do
  m=$(ev_mpl "$(build_of $b)") || exit 1
  for g in vibe-arm64 c; do
    ev_compile "$m" "cas.$g.$b" "$HERE/cas.mlb" -codegen $g "${CC[@]}" || exit 1
    ev_compile "$m" "casall.$g.$b" "$HERE/casall.mlb" -codegen $g "${CC[@]}" || exit 1
    ev_compile "$m" "casall.$g.$b.dbg" "$HERE/casall.mlb" -codegen $g -debug-runtime true "${CC[@]}" || exit 1
  done
done
for i in $(seq 1 "$RUNS"); do for g in vibe-arm64 c; do for b in main 86; do
  ev_run "example, $g: $b" '^1 1$' "$EV_O/bin/cas.$g.$b"
  for p in 1 4; do
    ev_run "every type, $g, release, procs $p: $b" '^casall ok$' "$EV_O/bin/casall.$g.$b" @mpl procs $p -- 2000
    ev_run "every type, $g, debug runtime, procs $p: $b" '^casall ok$' "$EV_O/bin/casall.$g.$b.dbg" @mpl procs $p -- 2000
  done
done; done; done
for g in vibe-arm64 c; do for b in main 86; do
  if [ $g-$b = vibe-arm64-main ]; then e="wrong (prints 0 0)"; w="wrong in every run"; else e="right (prints 1 1)"; w="right"; fi
  ev_row "example, $g: $b" "$e"
  for p in 1 4; do for d in release "debug runtime"; do ev_row "every type, $g, $d, procs $p: $b" "$w"; done; done
done; done
ev_note "Builds: main = upstream 45d66a4e0; 86 = fix-vibe-arm64-ignored-cas 198904085 (fork PR 86, one commit on it). vibe-arm64 is chosen with -codegen vibe-arm64; the default code generator is C."
ev_finish
