#!/usr/bin/env bash
# restrictAllocInBlock and big static transfers (fork PR 21): on upstream main, a constant IntInf shift of 24,192
# bits or more doesn't compile ("LimitCheck.restrictAllocInBlock: groups empty"). A compiler change: each program
# is compiled and run with upstream main and with the fork PR's head.
#   shift-N.sml               print (IntInf.log2 (IntInf.<< (1, 0wN))), for N = 24191 (compiles on main),
#                             24192, 24223 and 25600 (fail on main); right: it prints N
#   int-inf.const-shift.sml   the fork PR's regression test, against its .ok
# Usage: ./run.sh    Settings: SIDES ("main fix"; "main" alone is the watch's), MAIN_BUILD (up-e356; the
# watch sets main), MPL_UP_E356, MPL_GE, MPL_MAIN (existing compilers), and those of common/lib.sh.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
SIDES=${SIDES:-main fix}
MAIN_BUILD=${MAIN_BUILD:-up-e356}
side() { case " $SIDES " in *" $1 "*) return 0 ;; esac; return 1; }
EV_TLIMIT=${GE_TLIMIT:-300}

ev_init groups-empty "restrictAllocInBlock and big static transfers: upstream main against fork PR 21"
MAIN=$(ev_mpl "$MAIN_BUILD") || exit 1
side fix && { FIX=$(ev_mpl ge) || exit 1; }

# try MPL TAG SRC: compile SRC (with the basis) and run it; sets GOT (its output, one line) and TRY (ok, or why not)
try() {
  local m=$1 tag=$2 src=$3 base d
  base=$(basename "$src" .sml); d=$EV_O/work/$base; mkdir -p "$d"
  cp "$src" "$d/"
  printf '%s\n' '$(SML_LIB)/basis/basis.mlb' "$base.sml" > "$d/t.mlb"
  EV_LOCKED=0 EV_CWD=$d ev_exec "$d/c.$tag.log" "$m" -output "t.$tag" t.mlb
  if [ "$EV_STATUS" != exit ] || [ "$EV_RC" != 0 ]; then
    TRY="compile fails: $(grep -a -m1 -o -E 'restrictAllocInBlock: [a-z ]+' "$d/c.$tag.log" || grep -a -m1 -o -E 'Fail: [^.]*' "$d/c.$tag.log")"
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
judge() {
  if [ "$TRY" != ok ]; then record "$1" crashed "$TRY"
  elif [ "$GOT" = "$2" ]; then record "$1" right ""
  else record "$1" wrong "printed '$GOT', not '$2'"; fi
}

for n in 24191 24192 24223 25600; do
  for s in $SIDES; do
    case $s in main) m=$MAIN ;; fix) m=$FIX ;; esac
    try "$m" "$s" "$HERE/shift-$n.sml"; judge "shift $n bits, $s" "$n"
  done
done
okref=$(tr '\n' ' ' < "$HERE/int-inf.const-shift.ok" | sed 's/ *$//')
for s in $SIDES; do
  case $s in main) m=$MAIN ;; fix) m=$FIX ;; esac
  try "$m" "$s" "$HERE/int-inf.const-shift.sml"; judge "regression test int-inf.const-shift, $s" "$okref"
done

for n in 24191 24192 24223 25600; do
  if [ "$n" = 24191 ]; then e="compiles and prints 24191"; else e="compile fails: LimitCheck.restrictAllocInBlock: groups empty (Linux and macOS)"; fi
  side main && ev_row "shift $n bits, main" "$e"
  side fix && ev_row "shift $n bits, fix" "compiles and prints $n"
done
side main && ev_row "regression test int-inf.const-shift, main" "compile fails: groups empty"
side fix && ev_row "regression test int-inf.const-shift, fix" "compiles and prints its .ok (25600)"
ev_note "Each program is compiled with the basis, then run once. Right: it compiles, exits 0 and prints the expected value. A failed compile is counted as crashed, with the compiler's error."
ev_finish
