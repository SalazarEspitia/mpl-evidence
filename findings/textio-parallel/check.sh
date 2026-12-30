#!/usr/bin/env bash
# check.sh KIND MODE BIN [@mpl ARG... --]: runs one of the stream programs in a new folder and checks what it leaves there. Prints "all right"
# at the end when the program exits with 0, prints "done" and every file is as it should be; exits with the program's own code.
#   lines      streams-par, streams-opt: 64 files of 10 lines (MODE read: the files are made first, at procs 1, and only "done" counts)
#   forced     forced: 20 rounds, 20 files that hold "first;second;"
#   lostopen   lostopen: 200 files of one line (MODE isn't used)
set -u
kind=$1 mode=$2 bin=$3; shift 3
d=$(mktemp -d "${TMPDIR:-/tmp}/tio.XXXXXX"); trap 'rm -rf "$d"' EXIT; mkdir "$d/files" "$d/want"
case $kind in
  lines) args=("$mode" "$d/files"); for i in $(seq 0 63); do for j in 0 1 2 3 4 5 6 7 8 9; do echo "task $i line $j"; done > "$d/want/f$i"; done ;;
  forced) args=("$mode" 20 "$d/files"); for i in $(seq 0 19); do printf 'first;second;' > "$d/want/a$i"; done ;;
  lostopen) args=(200 "$d/files"); for i in $(seq 0 199); do echo "line $i" > "$d/want/f$i"; done ;;
esac
if [ "$mode" = read ]; then "$bin" @mpl procs 1 -- posix "$d/files" > /dev/null || exit 1; fi
"$bin" "$@" "${args[@]}" > "$d/stdout"; rc=$?; [ $rc = 0 ] || exit $rc
grep -q '^done$' "$d/stdout" || { echo "no last line"; exit 0; }
bad=0; for f in "$d"/want/*; do cmp -s "$f" "$d/files/$(basename "$f")" || bad=$((bad + 1)); done
if [ $bad = 0 ]; then echo "all right"; else echo "$bad of $(ls "$d/want" | grep -c .) files wrong"; fi
