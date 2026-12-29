#!/usr/bin/env bash
# Array.copy, ArraySlice.copy and Array.copyVec of 5 or more pointers store them with no write barrier (they are a
# memmove, GC_sequenceCopy); fork PR 60 copies them with the basis's SML loop, through the read and write barriers.
# Upstream main 45d66a4e0 against the fork PR's head on it.
#   program  fmtblocks.sml, an ordinary program: lines of text formatted block by block, in parallel, into one array;
#            mode slice (ArraySlice.copy per block) on main and the fix, and mode update (an Array.update per line,
#            the control) on main
#   test     array-copy-par.sml, the regression test of the fork PR's first version, its whole output against its
#            .ok, procs 1 and PROCS
#   cost     cost.sml, ns per element of a copy and of the Array.update loop, procs 1. Not run by default: a time
#            means something on a quiet machine only
# Usage: ./run.sh    Settings: PARTS ("program test"), SIDES ("main fix"; "main" alone is the watch's), RUNS (3 per
# row), ROUNDS (3), NLINES (1000000) and BLOCK (1000) for fmtblocks, PROCS (4; 3 under 4 cores), MAIN_BUILD (up-45d6;
# the watch sets main), MPL_UP_45D6, MPL_SEQLOOP, MPL_MAIN (existing compilers), and those of common/lib.sh.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
PARTS=${PARTS:-program test}
part() { case " $PARTS " in *" $1 "*) return 0 ;; esac; return 1; }
for p in $PARTS; do case $p in program|test|cost) ;; *) ev_say "unknown part $p (program, test, cost)"; exit 2 ;; esac; done
SIDES=${SIDES:-main fix}
side() { case " $SIDES " in *" $1 "*) return 0 ;; esac; return 1; }
RUNS=${RUNS:-3}; ROUNDS=${ROUNDS:-3}; NLINES=${NLINES:-1000000}; BLOCK=${BLOCK:-1000}
MAIN_BUILD=${MAIN_BUILD:-up-45d6}
if [ -z "${PROCS:-}" ]; then if [ "$(ev_cores)" -ge 4 ]; then PROCS=4; else PROCS=3; fi; fi
EV_TLIMIT=${COPY_TLIMIT:-120}

ev_init array-copy-barriers "Array.copy of pointers without the barriers: upstream main against fork PR 60"
for b in $SIDES; do
  case $b in main) M=$(ev_mpl "$MAIN_BUILD") || exit 1 ;; fix) M=$(ev_mpl seqloop) || exit 1 ;; *) ev_say "unknown side $b (main, fix)"; exit 2 ;; esac
  if part program; then ev_compile "$M" "fmtblocks.$b" "$HERE/fmtblocks.mlb" || exit 1; fi
  if part test; then ev_compile "$M" "array-copy-par.$b" "$HERE/array-copy-par.mlb" || exit 1; fi
  if part cost; then ev_compile "$M" "cost.$b" "$HERE/cost.mlb" || exit 1; fi
done

# test_run ROW BIN PROCS: ev_run, then a run it calls right must also have the .ok file's whole output (ev_run looks
# for one line only, and the test goes on after a line that says WRONG)
test_run() {
  local row=$1 out n
  EV_KEEP=all ev_run "$row" '^mixed shift left: ' "$2" @mpl procs "$3" --
  [ "$EV_RES" = right ] || return 0
  n=$(awk -F'\t' -v r="$row" '$1 == r' "$EV_O/runs.tsv" | grep -c .)
  out=$EV_O/runs/$(echo "$row" | tr -c 'A-Za-z0-9._\n-' '_').$n.txt
  if cmp -s "$out" "$HERE/array-copy-par.ok"; then
    [ "$EV_KEEP" = failed ] && rm -f "$out"
  else
    awk -F'\t' -v OFS='\t' -v n="$(grep -c . "$EV_O/runs.tsv")" 'NR == n { $2 = "wrong"; $4 = "output differs from the .ok" } { print }' \
      "$EV_O/runs.tsv" > "$EV_O/runs.tsv.new" && mv "$EV_O/runs.tsv.new" "$EV_O/runs.tsv"
    ev_say "    but its output differs from the .ok: wrong"
  fi
  return 0
}

if part program; then
  for i in $(seq 1 "$RUNS"); do
    for b in $SIDES; do ev_run "fmtblocks slice, $b, procs $PROCS" '^end: ok$' "$EV_O/bin/fmtblocks.$b" @mpl procs "$PROCS" -- slice "$ROUNDS" "$NLINES" "$BLOCK"; done
    if side main; then ev_run "fmtblocks update, main, procs $PROCS" '^end: ok$' "$EV_O/bin/fmtblocks.main" @mpl procs "$PROCS" -- update "$ROUNDS" "$NLINES" "$BLOCK"; fi
  done
  side main && ev_row "fmtblocks slice, main, procs $PROCS" "fails in the first round, in every run: a crash, rarely a wrong line"
  side main && ev_row "fmtblocks update, main, procs $PROCS" "all right (the control: the same lines through the write barrier)"
  side fix && ev_row "fmtblocks slice, fix, procs $PROCS" "all right"
fi
if part test; then
  for q in 1 "$PROCS"; do
    for i in $(seq 1 "$RUNS"); do
      for b in $SIDES; do test_run "array-copy-par, $b, procs $q" "$EV_O/bin/array-copy-par.$b" "$q"; done
    done
    side main && ev_row "array-copy-par, main, procs $q" "crashes in every run"
    side fix && ev_row "array-copy-par, fix, procs $q" "all right: the .ok's output"
  done
fi
if part cost; then
  # "down" (a child into its parent's array) is the case that crashes main, so it runs on the fix only
  for b in $SIDES; do
    for a in "1000000 50" "1000000 5 down"; do
      case "$b $a" in "main "*down) continue ;; esac
      # shellcheck disable=SC2086
      ev_exec "$EV_O/runs/cost.$b.txt" "$EV_O/bin/cost.$b" @mpl procs 1 -- $a
      if [ "$EV_STATUS" != exit ] || [ "$EV_RC" != 0 ]; then ev_row_text "cost $a, $b" "$EV_STATUS $EV_RC" "ends"; continue; fi
      while IFS= read -r l; do case $l in *": "*" ns per element") ev_row_text "cost: ${l%%: *}, $b" "${l#*: }" "see the README's table" ;; esac; done < "$EV_O/runs/cost.$b.txt"
    done
  done
fi
part program && ev_note "\`fmtblocks slice\`: $ROUNDS rounds; each formats $NLINES lines, block by block ($BLOCK lines), into one array with a parallel loop and an \`ArraySlice.copy\` per block, then checks every line. Right: exit 0 and a last line \`end: ok\`. \`update\` stores the same lines with an \`Array.update\` each. Nothing forces a collection."
part test && ev_note "\`array-copy-par\`: \`regression/array-copy-par.sml\` from the fork PR's first version (5e5780335). Right: exit 0 and exactly its \`.ok\`."
ev_note "$RUNS runs per row, sides alternating, default runtime settings. Whether main crashes depends on when the local collections run, so counts can differ between machines."
ev_finish
