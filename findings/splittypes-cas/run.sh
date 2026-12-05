#!/usr/bin/env bash
# splitTypes and compareAndSwap (fork PR 10): the optional passes splitTypes1 and splitTypes2 don't model
# Ref_cas and Array_cas, so on upstream main a program with a CAS fails to compile with them on (an SSA type error,
# or a SplitTypes Fail), or could be split wrongly. A compiler change: each program is compiled with the passes
# off (the default) and with -enable-pass splitTypes1 -enable-pass splitTypes2, on upstream main and on the fork
# PR's head; right: with the passes on it compiles and prints what it prints with them off, on the same build.
# Programs: splittypes-t1..t5 and ten more CAS cases (from the owner's tests/fork-pr10/cases).
# Usage: ./run.sh    Settings: SIDES ("main fix"; "main" alone is the watch's), MPL_MAIN, MPL_ST (existing
# compilers), and those of common/lib.sh.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
SIDES=${SIDES:-main fix}
EV_TLIMIT=${ST_TLIMIT:-300}
CASES="splittypes-t1 splittypes-t2 splittypes-t3 splittypes-t4 splittypes-t5 ac-con ac-bool ac-case rc-old-only ac-old-only cas-int cas-single rc-discard ac-discard bool-discard"
ON="-enable-pass splitTypes1 -enable-pass splitTypes2"

ev_init splittypes-cas "splitTypes and compareAndSwap: upstream main against fork PR 10"

# try MPL TAG CASE [FLAG...]: compile CASE.mlb with MPL and run it; sets GOT (its output, one line) and TRY (ok, or
# why not)
try() {
  local m=$1 tag=$2 c=$3 d; shift 3
  d=$EV_O/work/$c; mkdir -p "$d"
  EV_LOCKED=0 EV_CWD=$HERE ev_exec "$d/c.$tag.log" "$m" "$@" -output "$d/t.$tag" "$c.mlb"
  if [ "$EV_STATUS" != exit ] || [ "$EV_RC" != 0 ]; then
    TRY="compile fails: $(grep -a -m1 -o -E 'TypeError \([A-Za-z0-9]+\)' "$d/c.$tag.log" || grep -a -m1 -o -E 'SplitTypes[A-Za-z.]*: [A-Za-z ]+' "$d/c.$tag.log" || grep -a -m1 -o -E 'Fail: [^.]*' "$d/c.$tag.log")"
    [ "$TRY" = "compile fails: " ] && TRY="compile fails ($EV_STATUS $EV_RC)"
    GOT=""; return
  fi
  EV_CWD=$d ev_exec "$d/o.$tag" "$d/t.$tag"
  GOT=$(tr '\n' ' ' < "$d/o.$tag" | sed 's/ *$//')
  if [ "$EV_STATUS" = exit ] && [ "$EV_RC" = 0 ]; then TRY=ok
  elif [ "$EV_STATUS" = signal ]; then TRY="runs, then $EV_SIG"
  else TRY="runs, then $EV_STATUS $EV_RC"; fi
}
record() { printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$1" "$2" "${EV_MS:-0}" "$3" "${EV_PEAK_MB:-0}" "${EV_RC:-0}" >> "$EV_O/runs.tsv"; ev_say "  $1: $2${3:+ ($3)}"; }

for s in $SIDES; do
  case $s in main) m=$(ev_mpl main) || exit 1 ;; fix) m=$(ev_mpl st) || exit 1 ;; *) ev_say "unknown side $s (main, fix)"; exit 2 ;; esac
  for c in $CASES; do
    try "$m" "off.$s" "$c"
    if [ "$TRY" != ok ]; then record "passes off (the reference), $s" crashed "$c: $TRY"; continue; fi
    ref=$GOT; record "passes off (the reference), $s" right ""
    # shellcheck disable=SC2086
    try "$m" "on.$s" "$c" $ON
    if [ "$TRY" != ok ]; then record "splitTypes on, $s" crashed "$TRY"
    elif [ "$GOT" = "$ref" ]; then record "splitTypes on, $s" right ""
    else record "splitTypes on, $s" wrong "$c printed '$GOT', not '$ref'"; fi
    echo "$s	$c	$TRY	$GOT	$ref" >> "$EV_O/cases.tsv"
  done
done

for s in $SIDES; do
  ev_row "passes off (the reference), $s" "all 15 compile and run"
  case $s in
    main) ev_row "splitTypes on, main" "3 right of 15 (t4, t5, cas-int); the other 12 fail to compile: an SSA type error, SplitTypes' conTycon or mergeFresh, or RemoveUnused (macOS, 5677a3830; Linux on t1-t5: 2 of 5)" ;;
    fix) ev_row "splitTypes on, fix" "15 right of 15: each compiles and prints what it prints with the passes off" ;;
  esac
done
lst() { awk -F'\t' -v s="$1" -v w="$2" '$1 == s && (w == "ok" ? $3 == "ok" : $3 != "ok") { printf "%s%s", (n++ ? ", " : ""), $2 } END { if (!n) printf "none" }' "$EV_O/cases.tsv"; }
for s in $SIDES; do ev_note "$s with splitTypes on: compiled $(lst "$s" ok); failed to compile $(lst "$s" fail)."; done
ev_note "Each program is compiled twice on each build, with the passes off and with \`$ON\`, then run once each. Right: with the passes on it compiles, exits 0 and prints what the same build prints with them off. A failed compile is counted as crashed, with the compiler's error."
ev_finish
