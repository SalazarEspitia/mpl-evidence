#!/bin/sh
# Build the EBR stress harness against ebr.c from two commits, plus three
# mutants of main's ebr.c (controls). No MPL build: only ebr.c and ebr.h are
# taken from MPL's sources.
#
#   sh build.sh MPL_GIT OUT
#
# MPL_GIT  a git repository that has the commits below (MPLLang/mpl plus the
#          fork's fix-ebr-ordering branch; run.sh fetches them by hash)
# OUT      where sources and binaries go (created)
#
# Builds (each is OUT/ebr-NAME[.ARCH]):
#   main           ebr.c at upstream main ($MAIN, ad125186b)
#   fix            fork PR 51's ebr.c ($FIX, 953e54630)
#   ctl-skipcheck  main, counting every announcement as current: EBR gives no
#                  protection (must fail at once)
#   ctl-twobags    main with two limbo bags instead of three: frees one epoch
#                  too soon (must fail: shows the detector sees a free one
#                  epoch early, the size of the bug's effect)
#   ctl-sc         main with every EBR access seq_cst and a seq_cst fence after
#                  every announcement store and before the epoch load (must
#                  never fail)
# Settings: MAIN, FIX (commits), CC (default cc), CFLAGS (default -O2),
# ARCHS (macOS only: "arm64 x86_64" builds both, the x86-64 ones run under
# Rosetta 2; default: the native one).
set -eu

GIT=$1
OUT=$2
HERE=$(cd "$(dirname "$0")" && pwd)
MAIN=${MAIN:-ad125186b}
FIX=${FIX:-953e54630}
CC=${CC:-cc}
CFLAGS=${CFLAGS:--O2}
ARCHS=${ARCHS:-native}

mkdir -p "$OUT"
OUT=$(cd "$OUT" && pwd)

extract() { # name commit
  mkdir -p "$OUT/src-$1"
  git -C "$GIT" show "$2:runtime/gc/ebr.c" > "$OUT/src-$1/ebr.c"
  git -C "$GIT" show "$2:runtime/gc/ebr.h" > "$OUT/src-$1/ebr.h"
  echo "src-$1: $2 ($(git -C "$GIT" rev-parse "$2"))" >> "$OUT/sources.txt"
}

mutate() { # name old new: a copy of main's ebr.c with one change, applied exactly once
  name=$1; old=$2; new=$3
  d="$OUT/src-$name"
  if [ ! -f "$d/ebr.c" ]; then mkdir -p "$d"; cp "$OUT/src-main/ebr.c" "$OUT/src-main/ebr.h" "$d/"; fi
  f="$d/ebr.c"
  n=$(grep -cF -- "$old" "$f" || true)
  if [ "$n" != 1 ]; then echo "mutant $name: '$old' found $n times, expected 1" >&2; exit 2; fi
  OLD="$old" NEW="$new" perl -0pi -e 's/\Q$ENV{OLD}\E/$ENV{NEW}/' "$f"
  if [ "$(grep -cF -- "$old" "$f" || true)" != 0 ]; then echo "mutant $name: change not applied" >&2; exit 2; fi
}

: > "$OUT/sources.txt"
extract main "$MAIN"
extract fix "$FIX"

rm -rf "$OUT/src-ctl-skipcheck" "$OUT/src-ctl-twobags" "$OUT/src-ctl-sc"
mutate ctl-skipcheck \
  'if (UNPACK_EPOCH(otherann) == globalEpoch || UNPACK_QBIT(otherann))' \
  'if (1 || UNPACK_EPOCH(otherann) == globalEpoch || UNPACK_QBIT(otherann))'
mutate ctl-twobags \
  'int limboIdx = (ebr->local[mypid].limboIdx + 1) % 3;' \
  'int limboIdx = (ebr->local[mypid].limboIdx + 1) % 2;'
mutate ctl-sc \
  'return ebr->announce[ANNOUNCEMENT_PADDING * pid];' \
  'return __atomic_load_n(&(ebr->announce[ANNOUNCEMENT_PADDING * pid]), __ATOMIC_SEQ_CST);'
mutate ctl-sc \
  'ebr->announce[ANNOUNCEMENT_PADDING * pid] = ann;' \
  '__atomic_store_n(&(ebr->announce[ANNOUNCEMENT_PADDING * pid]), ann, __ATOMIC_SEQ_CST); __atomic_thread_fence(__ATOMIC_SEQ_CST);'
mutate ctl-sc \
  'size_t globalEpoch = ebr->epoch;' \
  '__atomic_thread_fence(__ATOMIC_SEQ_CST); size_t globalEpoch = __atomic_load_n(&(ebr->epoch), __ATOMIC_SEQ_CST);'
for m in ctl-skipcheck ctl-twobags ctl-sc; do
  echo "src-$m: src-main with:" >> "$OUT/sources.txt"
  diff -u "$OUT/src-main/ebr.c" "$OUT/src-$m/ebr.c" | sed -n '3,$p' | grep '^[-+]' | sed 's/^/    /' >> "$OUT/sources.txt" || true
done

if [ "$ARCHS" = native ]; then archs=native; else archs=$ARCHS; fi
for a in $archs; do
  if [ "$a" = native ]; then af=""; sfx=""; else af="-arch $a"; sfx=".$a"; fi
  for v in main fix ctl-skipcheck ctl-twobags ctl-sc; do
    # shellcheck disable=SC2086
    # -fno-tree-vectorize: EBR_new mallocs the aligned(128) EBR_local array (16-byte aligned only), and GCC 15 -O2
    # on x86-64 vectorizes its initialization with 32-byte aligned stores (vmovdqa ymm) for this harness's stub
    # layout, which fault (CI, 2026-12-02); MPL's own build uses 16-byte stores there. The leave/retire code is
    # scalar either way.
    $CC $CFLAGS $af -fno-tree-vectorize -fno-tree-slp-vectorize -std=gnu11 -Wall -Wextra -Wno-unused-parameter -I"$OUT/src-$v" -c -o "$OUT/ebr-$v$sfx.o" "$HERE/ebr-tu.c"
    # shellcheck disable=SC2086
    $CC $CFLAGS $af -std=gnu11 -Wall -Wextra -DVARIANT="\"$v$sfx\"" -I"$OUT/src-$v" -o "$OUT/ebr-$v$sfx" "$HERE/harness.c" "$OUT/ebr-$v$sfx.o" -lpthread
    # the code of EBR_leaveQuiescentState, for the record
    # shellcheck disable=SC2086
    $CC $CFLAGS $af -std=gnu11 -I"$OUT/src-$v" -S -o "$OUT/ebr-$v$sfx.s" "$HERE/ebr-tu.c"
  done
done
cat "$OUT/sources.txt"
echo "built: $(cd "$OUT" && ls | grep '^ebr-[a-z0-9.-]*$' | grep -v '\.[os]$' | tr '\n' ' ')"
