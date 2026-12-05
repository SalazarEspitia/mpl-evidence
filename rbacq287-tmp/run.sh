#!/usr/bin/env bash
# TEMPORARY (branch tmp-rbacq): the read barrier fast path's acquire field load (fix-rb-fastpath-acquire faf05bc08) on
# top of two fixes whose x86-64 failures were the fast-path skip (the C built with -fno-tree-sink removed them):
#   287      issue 287's program (src-acq/'s srcacq, copied unchanged) "arr 10 5000 700 1000 1 8 0 0" at procs 4 and 8,
#            on fork PR 52 (p52, fix-src-acq-window 26ac51fac) and on it with the branch (p52acq), builds alternating
#   lostcas  the compare-and-swap test (tests/fork-f1-cas's lostcas-stress.sml, copied unchanged) "NROUNDS 200000 10"
#            at procs 4 on fork PR 57 + fork PR 5 (f57b5) and on them with the branch (f57b5acq), builds alternating;
#            right = no refused swap (finding F2's later-round form, tests/linux-ci-f2 in the owner's notes)
# Usage: ./run.sh    Settings: PARTS ("287 lostcas"), RUNS (287 runs per row, 8), NROUNDS (1000), NRUNS (6), and
#   those of common/lib.sh.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../common/lib.sh"
PARTS=${PARTS:-287 lostcas}
part() { case " $PARTS " in *" $1 "*) return 0 ;; esac; return 1; }
RUNS=${RUNS:-8}; NROUNDS=${NROUNDS:-1000}; NRUNS=${NRUNS:-6}
EV_TLIMIT=300
ev_init rbacq287-tmp "Read barrier fast path: the acquire field load on fork PR 52 (issue 287) and fork PR 57 + PR 5 (refused swaps)"
CC=(-cc-opt -Wno-error=incompatible-pointer-types)
if part 287; then
  for b in p52 p52acq; do m=$(ev_mpl $b) || exit 1; ev_compile "$m" "srcacq.$b" "$HERE/srcacq.mlb" -detect-entanglement true "${CC[@]}" || exit 1; done
  A="arr 10 5000 700 1000 1 8 0 0"
  # shellcheck disable=SC2086
  for i in $(seq 1 "$RUNS"); do for p in 4 8; do for b in p52 p52acq; do
    ev_run "287, release: $b, procs $p" '^srcacq .* ok$' "$EV_O/bin/srcacq.$b" @mpl procs "$p" -- $A
  done; done; done
  for p in 4 8; do
    ev_row "287, release: p52, procs $p" "x86-64: wrong in some runs (4 of 16 on PR 57's build, 2026-12-04; 0 with -fno-tree-sink); aarch64 right"
    ev_row "287, release: p52acq, procs $p" "right"
  done
fi
if part lostcas; then
  for b in f57b5 f57b5acq; do m=$(ev_mpl $b) || exit 1; ev_compile "$m" "lostcas.$b" "$HERE/lostcas-stress.mlb" "${CC[@]}" || exit 1; done
  for i in $(seq 1 "$NRUNS"); do for b in f57b5 f57b5acq; do
    ev_run "lostcas $NROUNDS rounds, release: $b, procs 4" ' 0 with a refused swap' "$EV_O/bin/lostcas.$b" @mpl procs 4 -- "$NROUNDS" 200000 10
  done; done
  for b in f57b5 f57b5acq; do
    row="lostcas $NROUNDS rounds, release: $b, procs 4"
    ev_row "$row" "$([ $b = f57b5 ] && echo 'x86-64: refused swaps in later rounds in some runs (33 in 16,000 rounds, 2026-12-04); aarch64 none' || echo 'no refused swap')"
    pat=$(echo "$row" | tr -c 'A-Za-z0-9._\n-' '_')
    rr=$(cat "$EV_O"/runs/"$pat".*.txt 2>/dev/null | grep -a -o -E '^round [0-9]+: claimed-lost [0-9]+, refused [1-9][0-9]*' \
      | awk '{print "r" substr($2, 1, length($2) - 1)}' | sort -V | uniq -c | awk '{printf "%s%sx%s", (NR > 1 ? ", " : ""), $2, $1} END { if (NR == 0) printf "none" }')
    ev_row_text "rounds with refused swaps: $b" "$rr" "-"
  done
fi
ev_note "Builds: p52 = fix-src-acq-window 26ac51fac (fork PR 52); p52acq = p52 + fix-rb-fastpath-acquire faf05bc08; f57b5 = fix-cas-forwarded 617a1228c (fork PR 57) + fix-boot-depth0-chunk a0d46dd85 (fork PR 5); f57b5acq = f57b5 + faf05bc08."
ev_finish
