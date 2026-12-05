#!/usr/bin/env bash
# TEMPORARY (branch tmp-rbacq): every read barrier fast path in 37 compiled programs, and the order of its two loads,
# on upstream main ad125186b (build ad12, "main") and on fix-rb-fastpath-acquire d0eca883a (build acq2: the field is
# loaded with an acquire load, in the C code generator and in both native ones). The same scan as the owner's macOS
# run of 2026-12-04 (mpl-gc proofs/rb-fastpath-acquire/check/scan.sh), on this runner's compilers.
#   Programs: MPL's 13 examples (examples/, copied from ad125186b) and 24 parallel-ml-bench programs (cloned at a
#   pinned commit, with mpllib at the commit its sml.pkg pins).
#   Code generators: c (the runner's cc: GCC on Linux, Apple clang on macOS), clang (Linux only, when installed),
#   vibe (-codegen vibe-amd64 on x86-64, vibe-arm64 on arm64).
#   Each program is compiled with -detect-entanglement true -keep g -keep o; the program's own objects are
#   disassembled (objdump -d) and check_fastpath.py (copied from mpl-gc) finds each fast path (a test of header bit
#   30) and classifies its loads: ACQ_FIELD_FIRST, FIELD_FIRST (x86-64), PLAIN_FIELD_FIRST, LDP, HEADER_FIRST,
#   ACQ_FIRST_UNMATCHED, FIELD_FIRST_PATHS (x86-64: the field load is in the block before, on every path in). Unordered = HEADER_FIRST + LDP, and PLAIN_FIELD_FIRST on arm64 (x86-64 keeps loads in order).
#   Truth: the fast paths counted independently, in the generated C (acq2: CPointer_loadObjptrAcquire calls; main:
#   the header tests) or in the native assembly (header tests with 0x40000000; arm64 acq2: ldar instructions).
# Usage: ./run.sh    Settings: JOBS (compiles at once; default: cores, at most 4), PROGS (names, space-separated;
#   default all), CGS ("c clang vibe"), and those of common/lib.sh. Compiles only; runs no MPL program.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../common/lib.sh"
ev_init rbscan-tmp "Read barrier fast path: every fast path's load order in 37 compiled programs"

PML_URL=https://github.com/MPLLang/parallel-ml-bench
PML_REV=342bfd3bc66719cc777931ac99b66a2d31cd2492
LIB_URL=https://github.com/mpllang/mpllib
LIB_REV=6cfabda8fd78ffc8d9739abc456a7009bebb50a9
EXAMPLES="coins dedup dmm fib msort nn nqueens primes random ray reverb seam-carve tokens"
BENCHES="bfs-tree-entangled dedup-entangled bfs bignum-add centrality delaunay dense-matmul grep integrate linefit
low-d-decomp max-indep-set mcss msort-strings nearest-nbrs ocaml-binarytrees5 ocaml-game-of-life primes quickhull
raytracer suffix-array tinykaboom triangle-count wc"
c=$(ev_cores); JOBS=${JOBS:-$([ "$c" -gt 4 ] && echo 4 || echo "$c")}
CGS=${CGS:-c clang vibe}
case $(uname -m) in x86_64) VIBE=vibe-amd64; ARCH=x86_64 ;; *) VIBE=vibe-arm64; ARCH=arm64 ;; esac

S=$EV_O/src; mkdir -p "$S"
fetch() {  # URL REV DIR
  mkdir -p "$3" && git -C "$3" init -q && git -C "$3" fetch -q --depth 1 "$1" "$2" && git -C "$3" checkout -q FETCH_HEAD
}
fetch "$PML_URL" "$PML_REV" "$S/pml" || { ev_say "could not fetch parallel-ml-bench"; BENCHES=""; }
# mpllib as smlpkg installs it (the repository's lib/github.com/mpllang/mpllib), with the one change the owner's
# copy has: MPL.GC.internalBytesReclaimed is gone from MPL's basis at ad125186b, so its stats line prints "n/a"
if [ -n "$BENCHES" ]; then
  if fetch "$LIB_URL" "$LIB_REV" "$S/mpllib"; then
    L=$S/pml/mpl/lib/github.com/mpllang; mkdir -p "$L" && cp -R "$S/mpllib/lib/github.com/mpllang/mpllib" "$L/"
    sed -i.orig 's/(LargeInt.toString o MPL.GC.internalBytesReclaimed)/(fn () => "n\/a")/' "$L/mpllib/compat/mpl.sml"
  else ev_say "could not fetch mpllib"; BENCHES=""; fi
fi
# PROG NAME and MLB path, one per line
progs() {
  local n
  for n in $EXAMPLES; do echo "ex-$n $HERE/examples/src/$n/sources.mlb"; done
  for n in $BENCHES; do echo "pml-$n $S/pml/mpl/bench/$n/$n.mlb"; done
}
want() { [ -z "${PROGS:-}" ] && return 0; case " $PROGS " in *" $1 "*) return 0 ;; esac; return 1; }

cgs=""
for cg in $CGS; do
  case $cg in
    clang) [ "$(uname -s)" = Linux ] && command -v clang >/dev/null 2>&1 && cgs="$cgs clang" ;;
    *) cgs="$cgs $cg" ;;
  esac
done

D=$EV_O/scan
one() {  # KEY CG NAME MLB
  local key=$1 cg=$2 name=$3 mlb=$4 d=$D/$1-$2/$3 fl=() objs n
  mkdir -p "$d"
  # -Wno-error=incompatible-pointer-types: GCC 14 and later reject the real-ref CAS in c-chunk.h (upstream issue 283)
  case $cg in c) fl=(-cc-opt -Wno-error=incompatible-pointer-types) ;;
    clang) fl=(-cc clang -cc-opt -Wno-error=incompatible-pointer-types) ;; vibe) fl=(-codegen "$VIBE") ;; esac
  # parallel-ml-bench programs need its library's path variable and default types (as its Makefile passes them)
  case $name in pml-*) fl+=(-mlb-path-var 'COMPAT mpl' -default-type int64 -default-type word64) ;; esac
  if ! ( cd "$d" && "$M" -detect-entanglement true ${fl[@]+"${fl[@]}"} -keep g -keep o -output "$name" "$mlb" ) > "$d/compile.log" 2>&1; then
    echo FAILED > "$d/status"; return
  fi
  objs=$(ls "$d/$name".[0-9]*.o 2>/dev/null)
  # shellcheck disable=SC2086
  objdump -d --no-show-raw-insn $objs > "$d/$name.odis" 2>/dev/null
  python3 "$HERE/check_fastpath.py" "$d/$name.odis" > "$d/check.txt"
  python3 "$HERE/check_fastpath.py" --context 8 "$d/$name.odis" > "$d/listing.txt"
  # x86-64 has no acquire instruction to mark a fast path: keep the disassembly, to read unresolved cases by hand
  [ $ARCH = x86_64 ] && gzip -9 -c "$d/$name.odis" > "$d/odis.gz"
  if [ "$cg" = vibe ]; then
    n=$(cat "$d/$name".[0-9]*.s 2>/dev/null | grep -c -E '(#0x40000000|\$1073741824|\$0x40000000)([^0-9a-fx]|$)')
    [ "$key" = acq2 ] && [ $ARCH = arm64 ] && n=$(grep -c -E '[[:space:]]ldar[[:space:]]' "$d/$name.odis")
  elif [ "$key" = acq2 ]; then
    n=$(cat "$d/$name".[0-9]*.c 2>/dev/null | grep -c 'CPointer_loadObjptrAcquire (')
  else
    n=$(cat "$d/$name".[0-9]*.c 2>/dev/null | grep -c -E 'Word64_andb \(O\(Word64, .*, -8\), (\(Word64\)\()?0x40000000')
  fi
  echo "$n" > "$d/truth"
  echo ok > "$d/status"
  rm -f "$d/$name" "$d"/*.o   # the executable and objects: large, and the disassembly has what is checked
}

for key in ad12 acq2; do
  M=$(ev_mpl "$key") || exit 1
  for cg in $cgs; do
    t0=$(date +%s)
    while read -r name mlb; do
      want "$name" || continue
      one "$key" "$cg" "$name" "$mlb" < /dev/null &
      while [ "$(jobs -rp | wc -l)" -ge "$JOBS" ]; do wait -n 2>/dev/null || sleep 1; done
    done < <(progs)
    wait
    b=$([ $key = ad12 ] && echo main || echo acq2)
    cgname=$([ "$cg" = vibe ] && echo "$VIBE" || echo "$cg")
    # totals over the programs: classes, truth, failures
    python3 - "$D/$key-$cg" "$ARCH" > "$D/$key-$cg.total" <<'EOF'
import os, re, sys
from collections import Counter
d, arch = sys.argv[1], sys.argv[2]
cls, truth, progs, fails, under = Counter(), 0, 0, [], []
for name in sorted(os.listdir(d)):
    p = os.path.join(d, name)
    st = open(os.path.join(p, "status")).read().strip() if os.path.exists(os.path.join(p, "status")) else "?"
    if st != "ok":
        fails.append(name); continue
    progs += 1
    last = open(os.path.join(p, "check.txt")).read().strip().splitlines()[-1]
    c = Counter({k: int(v) for k, v in re.findall(r"(\w+)=(\d+)", last)})
    cls.update(c)
    t = int(open(os.path.join(p, "truth")).read().strip() or 0)
    truth += t
    if sum(c.values()) < t: under.append(f"{name} {sum(c.values())}/{t}")
unordered = cls["HEADER_FIRST"] + cls["LDP"] + (cls["PLAIN_FIELD_FIRST"] if arch == "arm64" else 0)
print(f"{progs}|{len(fails)}|{sum(cls.values())}|{truth}|{unordered}|"
      + " ".join(f"{k}={cls[k]}" for k in sorted(cls)) + "|" + " ".join(fails) + "|" + "; ".join(under))
EOF
    IFS='|' read -r np nf found truth unord classes failed under < "$D/$key-$cg.total"
    exp=$([ $b = main ] && echo "macOS clang/GCC 16: most header first, the rest plain field first; vibe: plain field first (x86-64 vibe: field first)" || echo "unordered 0: every fast path ACQ_FIELD_FIRST (x86-64: FIELD_FIRST), a few ACQ_FIRST_UNMATCHED")
    ev_row_text "scan: $b, $cgname, fast paths" "unordered $unord of $found found (truth $truth) in $np programs: ${classes:-none}${under:+; found below truth: $under} ($(( $(date +%s) - t0 )) s)" "$exp"
    ev_row_text "scan: $b, $cgname, compile failures" "$nf${failed:+ ($failed)}" "0"
  done
done

# keep the small files: per program the checker's output, the listing, the truth and the compile log
for d in "$D"/*/*/; do
  r=$EV_O/runs/scan/${d#"$D"/}; mkdir -p "$r"
  cp "$d"/check.txt "$d"/listing.txt "$d"/truth "$d"/status "$d"/compile.log "$d"/odis.gz "$r" 2>/dev/null
done
cp "$D"/*.total "$EV_O/runs/scan/" 2>/dev/null
ccv=$(cc --version 2>/dev/null | head -1); clv=$(clang --version 2>/dev/null | head -1)
ev_note "scan: cc is \`${ccv:-?}\`$([ -n "$clv" ] && echo "; clang is \`$clv\`"); objdump is \`$(objdump --version 2>/dev/null | head -1)\`; $JOBS compiles at once. Programs: MPL's examples at ad125186b and parallel-ml-bench ${PML_REV:0:9} (mpllib ${LIB_REV:0:9}). Per program: runs/scan/BUILD-CG/NAME/ (check.txt, listing.txt with 8 instructions before each HEADER_FIRST or ACQ_FIRST_UNMATCHED case, truth, compile.log)."
ev_note "Builds: main = upstream ad125186b; acq2 = fix-rb-fastpath-acquire d0eca883a (on ad125186b): the fast path's field load is an acquire load (CPointer_loadObjptrAcquire in C; ldar in vibe-arm64; a plain mov in vibe-amd64, ordered by x86-TSO)."
ev_finish
