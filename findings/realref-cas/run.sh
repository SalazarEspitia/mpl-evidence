#!/usr/bin/env bash
# The real-ref CAS fix, fork PR 53 and upstream PR 295 (include/c-chunk.h: RefR64_cas and
# RefR32_cas, macros that called __sync_val_compare_and_swap on a Real64* or a Real32*, become functions that do the
# CAS on the bits through Word64* or Word32* and take the ref as Objptr) on Linux, with the runner's default gcc
# (GCC 15 on ubuntu-latest, GCC 13 on ubuntu-24.04-arm). Builds:
#   ad12   upstream main ad125186b (PR 280's merge)
#   rr     the fix, branch fix-realref-cas 1c608c498 (three commits on ad125186b: the fix, its regression test and a
#          README paragraph)
#   rr47   the fix merged with fork PR 47's head de7013cb7 (upstream PR 284: the pointer and real-array CAS taking
#          Objptr)
# Programs, each against its .ok: realref and realref32 (one CAS on a real ref, a Real32 ref), real-ref-cas (the
# fix's regression test: success, failure, 0.0 against ~0.0), realrefpar (4000 parallel CAS-loop adds of 1.0 into a
# real ref and a Real32 ref; the sums must be 4000) and realcas (the real-array CAS of fork PR 47, which the fix
# doesn't change: without PR 47 it fails with GCC 14 and later). Each is compiled once per build with MPL's default
# C compiler (a failed compile is the row's result, with the CAS functions named in the compiler's errors), then run
# RUNS times at procs PROCS. Only atomicity and the join are relied on: no order between tasks, and no identity of
# immutable values (the CASed values are reals, compared by value).
# Usage: ./run.sh    Settings: RUNS (3), PROCS (4), PROGS, SIDES ("ad12 rr rr47"), MPL_AD12, MPL_RR and MPL_RR47
# (existing compilers), and those of common/lib.sh.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
RUNS=${RUNS:-3}
PROCS=${PROCS:-4}
PROGS=${PROGS:-realref realref32 real-ref-cas realrefpar realcas}
SIDES=${SIDES:-ad12 rr rr47}
EV_TLIMIT=${CAS_TLIMIT:-300}

ev_init realref-cas "The real-ref CAS fix on Linux with the runner's gcc"
CCV=$(${CC:-gcc} --version 2>/dev/null | head -1)

# record ROW RESULT DETAIL: one line of runs.tsv, as ev_run writes it
record() { printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$1" "$2" "${EV_MS:-0}" "$3" "${EV_PEAK_MB:-0}" "${EV_RC:-0}" >> "$EV_O/runs.tsv"; ev_say "  $1: $2${3:+ ($3)}"; }
# caserr LOG: the number of errors, the CAS functions named where they were reported ("RefR64_cas x1", from the
# "argument N of" errors and the "in expansion of macro" notes, whatever quotes the compiler uses), and the first error
caserr() {
  local n f e
  n=$(grep -a -c 'error:' "$1")
  f=$(grep -a -E 'argument [0-9]+ of|in expansion of macro' "$1" | grep -a -o -E '(Ref|Array)[A-Z0-9]+_cas' | sort | uniq -c \
      | awk '{ printf "%s%s x%s", (NR > 1 ? ", " : ""), $2, $1 }')
  e=$(grep -a -m1 -o -E 'error: [^[]{1,110}' "$1" || grep -a -m1 -o -E 'Fail: [^.]{1,90}' "$1" || echo "$EV_STATUS $EV_RC")
  echo "$n error(s)${f:+, at $f}; first: $e"
}

for b in $SIDES; do
  M=$(ev_mpl "$b") || exit 1
  for p in $PROGS; do
    row="$p, $b"; d=$EV_O/work/$p.$b; mkdir -p "$d"; cp "$HERE/$p.sml" "$d/"
    printf '%s\n' '$(SML_LIB)/basis/basis.mlb' '$(SML_LIB)/basis/mlton.mlb' '$(SML_LIB)/basis/fork-join.mlb' \
      "$p.sml" > "$d/t.mlb"
    EV_LOCKED=0 EV_CWD=$d ev_exec "$d/compile.log" "$M" -output t t.mlb
    if [ "$EV_STATUS" != exit ] || [ "$EV_RC" != 0 ]; then
      record "$row" crashed "compile fails: $(caserr "$d/compile.log")"
      cp "$d/compile.log" "$EV_O/runs/compile.$p.$b.txt"
      continue
    fi
    for i in $(seq 1 "$RUNS"); do
      out=$EV_O/runs/$p.$b.$i.txt
      EV_CWD=$d ev_exec "$out" "$d/t" @mpl procs "$PROCS" --
      if [ "$EV_STATUS" = exit ] && [ "$EV_RC" = 0 ] && cmp -s "$out" "$HERE/$p.ok"; then record "$row" right ""
      elif [ "$EV_STATUS" = exit ] && [ "$EV_RC" = 0 ]; then record "$row" wrong "printed '$(tr '\n' '|' < "$out" | cut -c1-100)'"
      elif [ "$EV_STATUS" = hung ]; then record "$row" hung "killed at ${EV_TLIMIT} s"
      else record "$row" crashed "$EV_STATUS ${EV_SIG:-rc $EV_RC}"; fi
    done
  done
done

for b in $SIDES; do
  for p in $PROGS; do
    case $p.$b in
      realcas.ad12|realcas.rr) e="x86-64 (GCC 15): compile fails (ArrayR64_cas, ArrayR32_cas: fork PR 47's case); aarch64 (GCC 13): right" ;;
      *.ad12) e="compile fails (RefR64_cas or RefR32_cas: __sync_val_compare_and_swap on a real pointer)" ;;
      *) e="right: compiles and prints its .ok" ;;
    esac
    ev_row "$p, $b" "$e"
  done
done
ev_note "C compiler: ${CC:-gcc} ($CCV), MPL's default flags (\`-w\` included). Each program is compiled once per build, then run $RUNS times at procs $PROCS. Right: exit 0 and the output equal to the program's .ok. A failed compile is counted as crashed, with the number of errors, the CAS functions they name, and the first error."
ev_note "Builds: ad12 = upstream main ad125186b; rr = the fix, branch fix-realref-cas 1c608c498 (fork PR 53, on ad125186b); rr47 = 1c608c498 merged with fork PR 47's head de7013cb7."
ev_finish
