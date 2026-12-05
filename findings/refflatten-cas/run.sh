#!/usr/bin/env bash
# refFlatten and compareAndSwap (issue 268): on upstream main, a CAS on a ref whose contents refFlatten flattens
# makes the compiler fail its SSA2 type check. Fork PR 37 ties the CAS's expected and new values to the contents.
# A compiler change, so each program is compiled and run with:
#   main      upstream main
#   off       upstream main with -disable-pass refFlatten: the reference output
#   fix       the fork PR's head
# Programs: issue 268's own (t268.sml), eleven variants and all of them together (t268b..t268l, t268all, from the
# owner's notes), and the fork PR's regression test (ref-flatten-cas.sml, against its .ok).
# Usage: ./run.sh    Settings: SIDES ("main fix"; "main" alone is the watch's), MPL_MAIN, MPL_RF (existing
# compilers), and those of common/lib.sh.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
SIDES=${SIDES:-main fix}
side() { case " $SIDES " in *" $1 "*) return 0 ;; esac; return 1; }
EV_TLIMIT=${RF_TLIMIT:-300}

ev_init refflatten-cas "refFlatten and compareAndSwap (issue 268): upstream main against fork PR 37"
MAIN=$(ev_mpl main) || exit 1
side fix && { FIX=$(ev_mpl rf) || exit 1; }

# try ROW MPL TAG SRC [FLAG...]: compile SRC (with the basis and MLton's library) with MPL, run it, and set GOT to
# its output (one line) and TRY to ok, or to why not (the compile's first error, or the run's status)
try() {
  local row=$1 m=$2 tag=$3 src=$4 base d; shift 4
  base=$(basename "$src" .sml); d=$EV_O/work/$base; mkdir -p "$d"
  cp "$src" "$d/"
  printf '%s\n' '$(SML_LIB)/basis/basis.mlb' '$(SML_LIB)/basis/mlton.mlb' "$base.sml" > "$d/t.mlb"
  EV_LOCKED=0 EV_CWD=$d ev_exec "$d/c.$tag.log" "$m" "$@" -output "t.$tag" t.mlb
  if [ "$EV_STATUS" != exit ] || [ "$EV_RC" != 0 ]; then
    TRY="compile fails: $(grep -a -m1 -o -E 'TypeError \([A-Za-z0-9]+\)' "$d/c.$tag.log" || grep -a -m1 -o -E 'Fail: [^.]*' "$d/c.$tag.log")"
    [ "$TRY" = "compile fails: " ] && TRY="compile fails ($EV_STATUS $EV_RC)"
    GOT=""; return
  fi
  EV_CWD=$d ev_exec "$d/o.$tag" "$d/t.$tag"
  GOT=$(tr '\n' ' ' < "$d/o.$tag" | sed 's/ *$//')
  if [ "$EV_STATUS" = exit ] && [ "$EV_RC" = 0 ]; then TRY=ok
  elif [ "$EV_STATUS" = signal ]; then TRY="runs, then $EV_SIG"
  else TRY="runs, then $EV_STATUS $EV_RC"; fi
}
# record ROW RESULT DETAIL: one line of runs.tsv, as ev_run writes it
record() { printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$1" "$2" "${EV_MS:-0}" "$3" "${EV_PEAK_MB:-0}" "${EV_RC:-0}" >> "$EV_O/runs.tsv"; ev_say "  $1: $2${3:+ ($3)}"; }
# judge ROW REF: record the last try against the reference output REF
judge() {
  if [ "$TRY" != ok ]; then record "$1" crashed "$TRY"
  elif [ "$GOT" = "$2" ]; then record "$1" right ""
  else record "$1" wrong "printed '$GOT', not '$2'"; fi
}

# 1. issue 268's program, and 2. the variants: the reference is main with refFlatten off
for f in "$HERE"/t268.sml "$HERE"/t268?.sml "$HERE"/t268all.sml; do
  b=$(basename "$f" .sml)
  case $b in t268) grp="issue 268's program" ;; *) grp="variants" ;; esac
  try "$grp" "$MAIN" off "$f" -disable-pass refFlatten
  if [ "$TRY" != ok ]; then record "$grp, refFlatten off (the reference)" crashed "$b: $TRY"; continue; fi
  ref=$GOT; record "$grp, refFlatten off (the reference)" right ""
  if [ "$b" = t268all ] && [ "$ref" != "$(tr '\n' ' ' < "$HERE/t268all.ok" | sed 's/ *$//')" ]; then
    ev_note "t268all with refFlatten off printed '$ref', which is not t268all.ok"
  fi
  if side main; then try "$grp, main" "$MAIN" main "$f"; judge "$grp, main" "$ref"; fi
  if side fix; then try "$grp, fix" "$FIX" fix "$f"; judge "$grp, fix" "$ref"; fi
done

# 3. the fork PR's regression test, against its .ok
okref=$(tr '\n' ' ' < "$HERE/ref-flatten-cas.ok" | sed 's/ *$//')
for s in $SIDES; do
  case $s in main) m=$MAIN ;; fix) m=$FIX ;; esac
  try "regression test, $s" "$m" "$s" "$HERE/ref-flatten-cas.sml"; judge "regression test ref-flatten-cas, $s" "$okref"
done

ev_row "issue 268's program, refFlatten off (the reference)" "compiles and prints 0"
side main && ev_row "issue 268's program, main" "compile fails: TypeError (SSA2) (Linux and macOS)"
side fix && ev_row "issue 268's program, fix" "right: prints 0, as with refFlatten off"
ev_row "variants, refFlatten off (the reference)" "12 of 12 compile and run"
side main && ev_row "variants, main" "2 right of 12 (t268d, t268h); the other 10 fail to compile, TypeError (SSA2)"
side fix && ev_row "variants, fix" "12 right of 12: the output of refFlatten off"
side main && ev_row "regression test ref-flatten-cas, main" "compile fails: TypeError (SSA2)"
side fix && ev_row "regression test ref-flatten-cas, fix" "right: prints its .ok"
ev_note "Each program is compiled with the basis and MLton's library (\`t.mlb\`), then run once. Right: it compiles, exits 0, and prints what upstream main prints with \`-disable-pass refFlatten\` (the regression test: its \`.ok\`). A failed compile is counted as crashed, with the compiler's error."
ev_finish
