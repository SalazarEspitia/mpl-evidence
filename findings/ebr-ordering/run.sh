#!/usr/bin/env bash
# EBR memory ordering (fork PR 51): a hardware stress test of runtime/gc/ebr.c. harness.c is linked against ebr.c
# unchanged, from upstream main (ad125186b) and fork PR 51 (953e54630), and three mutants of main's (controls:
# ctl-skipcheck gives no protection and must fail; ctl-twobags frees one epoch early and should fail; ctl-sc makes
# every EBR access seq_cst with fences and must never fail). See README.md for the patterns, the detector and what
# a failure shows. No MPL build: build.sh compiles ebr.c alone.
# Each run is one harness process for SECS seconds; it is right when it detects no use after free (exit 0).
# Usage: ./run.sh    Settings:
#   PARTS     "base threads long" (default all three):
#               base     every config x every build, 1 writer + 1 reader, RUNS runs (the failing controls: 1 run)
#               threads  CONFIGS_T x THREADS x builds main fix ctl-sc, RUNS_T runs
#               long     CONFIGS_L, builds main and fix, RUNS_L runs of SECS_L s; rows "CONFIG 10s, ..."
#   RUNS (3), SECS (3), RUNS_T (2), RUNS_L (5), SECS_L (10), THREADS ("1+3 2+6 1+14", writers+readers; rows with
#   more threads than the machine's cores are left out), CONFIGS, CONFIGS_T, CONFIGS_L, ARCHS (macOS: "arm64
#   x86_64" when Rosetta 2 is installed, the x86-64 builds running on the same cores in their TSO mode; else arm64;
#   Linux: the native one), BUILDS_ONLY (a subset of the builds), MPL_GIT (a git repository that has the two
#   commits; default: fetched from GitHub into EV_BUILDS/ebr-src.git), PIN=1 (Linux: pin thread i to core i), CC,
#   CFLAGS (-O2), and those of common/lib.sh.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
PARTS=${PARTS:-base threads long}
part() { case " $PARTS " in *" $1 "*) return 0 ;; esac; return 1; }
RUNS=${RUNS:-3}; SECS=${SECS:-3}; RUNS_T=${RUNS_T:-2}; RUNS_L=${RUNS_L:-5}; SECS_L=${SECS_L:-10}
THREADS=${THREADS:-1+3 2+6 1+14}
MAIN=ad125186b0d759956577a3525c307dd9509d529d
FIX=953e54630902f5d80f243b54796aa5d2f0799101
EV_TLIMIT=${EV_TLIMIT:-$(( (SECS_L > SECS ? SECS_L : SECS) + 60 ))}

ev_init ebr-ordering "EBR memory ordering: ebr.c under stress on hardware, upstream main against fork PR 51"

if [ -z "${ARCHS:-}" ]; then
  if [ "$(uname -s)" = Darwin ]; then
    if /usr/bin/arch -x86_64 /usr/bin/true 2>/dev/null; then ARCHS="arm64 x86_64"
    else ARCHS=arm64; ev_note "Rosetta 2 isn't installed: no x86-64 (TSO) rows."; fi
  else ARCHS=$(uname -m); fi
fi

# ---- the sources: ebr.c and ebr.h of the two commits
if [ -z "${MPL_GIT:-}" ]; then
  MPL_GIT=$EV_BUILDS/ebr-src.git
  if [ ! -d "$MPL_GIT" ]; then mkdir -p "$EV_BUILDS" && git init -q --bare "$MPL_GIT" || exit 1; fi
  for c in "up $MAIN" "fork $FIX"; do
    set -- $c
    url=https://github.com/MPLLang/mpl.git; [ "$1" = fork ] && url=https://github.com/SalazarEspitia/mpl.git
    git -C "$MPL_GIT" cat-file -e "$2^{commit}" 2>/dev/null \
      || git -C "$MPL_GIT" fetch -q --depth 1 "$url" "$2" \
      || { ev_say "couldn't fetch $1:$2"; exit 1; }
  done
fi
B=$EV_O/bin
cflags=${CFLAGS:--O2}
CC=${CC:-cc}
if [ "$(uname -s)" = Darwin ] && [ "$ARCHS" != "$(uname -m)" ]; then BARCHS=$ARCHS; else BARCHS=native; fi
EV_LOCKED=0 ev_exec "$B/build.log" env ARCHS="$BARCHS" CC="$CC" CFLAGS="$cflags" MAIN=$MAIN FIX=$FIX \
  sh "$HERE/build.sh" "$MPL_GIT" "$B"
if [ "$EV_STATUS" != exit ] || [ "$EV_RC" != 0 ]; then
  ev_say "build failed: $B/build.log"; tail -20 "$B/build.log" >&2; exit 1
fi
ev_note "Sources: $(grep '^src-[a-z0-9]*:' "$B/sources.txt" | grep -v 'src-main with' | sed 's/ (.*//' | tr '\n' ';' | sed 's/;$//; s/;/; /g') (fork PR 51's head, the same tree as 852739f23). Controls: main's ebr.c with one change each (build.sh). Compiler: $($CC --version 2>&1 | head -1), $cflags."
cp "$B/sources.txt" "$EV_O/sources.txt"

bin() { # variant arch: the binary's path
  if [ "$BARCHS" = native ]; then echo "$B/ebr-$1"; else echo "$B/ebr-$1.$2"; fi
}
have() { [ -x "$(bin "$1" "$2")" ] && { [ -z "${BUILDS_ONLY:-}" ] || case " $BUILDS_ONLY " in *" $1 "*) true ;; *) false ;; esac; }; }
alabel() { if [ "$BARCHS" = native ]; then uname -m; else echo "$1"; fi; }

# the configs: NAME=ARGS
cfg_args() {
  case $1 in
    mp0) echo "-p mp -M 0 -D 1000 -L 1000 -x 8" ;;
    mp1) echo "-p mp -M 1 -D 1000 -L 1000 -x 8" ;;
    mp3) echo "-p mp -M 3 -D 1000 -L 1000 -x 8" ;;
    mp3-nolag) echo "-p mp -M 3 -D 1000 -L 0 -x 8" ;;
    sb0) echo "-p sb -M 0 -D 300 -x 4" ;;
    sb1) echo "-p sb -M 1 -D 300 -x 4" ;;
    sb3) echo "-p sb -M 3 -D 300 -x 4" ;;
    *) ev_say "unknown config $1"; exit 2 ;;
  esac
}
CONFIGS=${CONFIGS:-mp0 mp1 mp3 mp3-nolag sb0 sb1 sb3}
CONFIGS_T=${CONFIGS_T:-mp3 sb0 sb3}
CONFIGS_L=${CONFIGS_L:-mp0 mp1 sb0}
expect_for() { # variant
  case $1 in
    fix|ctl-sc) echo "never fails" ;;
    ctl-skipcheck) echo "fails in every run (no protection)" ;;
    ctl-twobags) echo "fails (a free one epoch early)" ;;
    main) echo "may fail: the finding" ;;
  esac
}
cell() { # label config threads variant arch runs secs
  local lab=$1 cfg=$2 thr=$3 v=$4 a=$5 n=$6 s=$7 w r row i
  w=${thr%+*}; r=${thr#*+}
  row="$lab, $thr, $v, $(alabel "$a")"
  for i in $(seq 1 "$n"); do
    # shellcheck disable=SC2046
    ev_run "$row" ' detections=0 ' "$(bin "$v" "$a")" $(cfg_args "$cfg") -w "$w" -r "$r" -s "$s" -S "$i" ${PIN:+-a}
  done
  ev_row "$row" "$(expect_for "$v")"
}
ncores=$(ev_cores)

if part base; then
  for a in $ARCHS; do
    for cfg in $CONFIGS; do
      for v in main fix ctl-sc ctl-twobags ctl-skipcheck; do
        have "$v" "$a" || continue
        n=$RUNS; case $v in ctl-twobags|ctl-skipcheck) n=1 ;; esac
        cell "$cfg" "$cfg" 1+1 "$v" "$a" "$n" "$SECS"
      done
    done
  done
  ev_note "base: 1 writer + 1 reader, $RUNS runs of $SECS s per row (the two failing controls: 1 run)."
fi
if part threads; then
  skipped=""
  for a in $ARCHS; do
    for thr in $THREADS; do
      if [ $(( ${thr%+*} + ${thr#*+} )) -gt "$ncores" ]; then
        case " $skipped " in *" $thr "*) ;; *) skipped="$skipped $thr" ;; esac; continue
      fi
      for cfg in $CONFIGS_T; do
        for v in main fix ctl-sc; do have "$v" "$a" && cell "$cfg" "$cfg" "$thr" "$v" "$a" "$RUNS_T" "$SECS"; done
      done
    done
  done
  ev_note "threads: $RUNS_T runs of $SECS s per row${skipped:+; left out (more threads than the $ncores cores):$skipped}."
fi
if part long; then
  for a in $ARCHS; do
    for cfg in $CONFIGS_L; do
      for v in main fix; do have "$v" "$a" && cell "$cfg ${SECS_L}s" "$cfg" 1+1 "$v" "$a" "$RUNS_L" "$SECS_L"; done
    done
  done
  ev_note "long: $RUNS_L runs of $SECS_L s per row (rows \"CONFIG ${SECS_L}s\": $CONFIGS_L, as in base, run longer)."
fi

# detections per row, from the harness's RESULT lines
{
  printf 'row\truns\tfailed\tdetections\tpoison\tchanged\twaf\treader_iters\tfrees\tseconds\n'
  for f in "$EV_O"/runs/*.txt; do
    [ -r "$f" ] || continue
    grep -h '^RESULT' "$f" | sed "s|^|$(basename "$f" | sed -E 's/\.[0-9]+\.txt$//')	|"
  done | awk -F'\t' '{
      row = $1; line = $2
      d = line; sub(/.* detections=/, "", d); sub(/ .*/, "", d)
      p = line; sub(/.* poison=/, "", p); sub(/ .*/, "", p)
      c = line; sub(/.* changed=/, "", c); sub(/ .*/, "", c)
      w = line; sub(/.* waf=/, "", w); sub(/ .*/, "", w)
      it = line; sub(/.* reader_iters=/, "", it); sub(/ .*/, "", it)
      fr = line; sub(/.* frees=/, "", fr); sub(/ .*/, "", fr)
      s = line; sub(/.* s=/, "", s); sub(/ .*/, "", s)
      if (!(row in n)) order[++k] = row
      n[row]++; fail[row] += (d > 0); D[row] += d; P[row] += p; C[row] += c; W[row] += w; I[row] += it; F[row] += fr; S[row] += s
    } END { for (i = 1; i <= k; i++) { r = order[i]; printf "%s\t%d\t%d\t%d\t%d\t%d\t%d\t%d\t%d\t%g\n", r, n[r], fail[r], D[r], P[r], C[r], W[r], I[r], F[r], S[r] } }'
} > "$EV_O/detections.tsv"
# the run totals per build and architecture
awk -F'\t' '{ n = split($1, f, ", "); k = f[n - 1] ", " f[n]; if (!(k in t)) o[++m] = k; t[k]++; if ($2 != "right") b[k]++ }
  END { s = ""; for (i = 1; i <= m; i++) s = s (i > 1 ? "; " : "") o[i] " " (b[o[i]] + 0) " of " t[o[i]]; print s }' "$EV_O/runs.tsv" \
  > "$EV_O/totals.txt"
ev_note "Runs that detected a use after free, per build and architecture: $(cat "$EV_O/totals.txt")."
ev_note "Per-row detections (poison, changed, waf), reader iterations and frees: detections.tsv (row names with _ for punctuation)."
ev_finish
