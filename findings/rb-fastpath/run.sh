#!/usr/bin/env bash
# The read barrier's inlined fast path loads the field and the header with two plain loads, so the header can be read
# first (by the C compiler, or by an arm64 processor) and an entangled read skips the barrier. Fork PR 58
# (fix-rb-fastpath-acquire d5ba2d9c3, build rbf) loads the field with an acquire load; upstream main ad125186b (build
# ad12) is "main". Parts (PARTS):
#   compile  rbmp.sml compiled by each build with this machine's C compiler (-keep g -keep o; -cc-opt -g for the line
#            table), at MPL's default -O1 and at -O2: in the reader's loop, is the field loaded before or after the
#            header test, and with which instruction? One row per build and level.
#   witness  rbrepro.sml "wit 200 5000" (10^6 rounds per run), builds alternating: rounds where READER got WRITER's
#            new value through the fast path without the barrier (a "skip", confirmed by a later barriered read).
#   vibe     the same witness with upstream's experimental native code generator (-codegen vibe-amd64 on x86-64,
#            vibe-arm64 on arm64), on both builds; rbmp's generated assembly kept and its acquire loads (ldar)
#            counted.
#   scan     every fast path in 37 compiled programs (MPL's 13 examples, from the build's src/examples, and 24
#            parallel-ml-bench programs, cloned at a pinned commit with mpllib at the commit its sml.pkg pins), with
#            this machine's cc, clang (Linux only, when installed) and the native code generator: each program's
#            objects are disassembled and check_fastpath.py classifies the order of each fast path's two loads.
#            Compiles only.
#   287      issue 287's program (../src-acq/srcacq.mlb, "arr 10 5000 700 1000 1 8 0 0") at procs 4 and 8 on fork
#            PR 52 (p52, the fix for that issue's window) and on fork PR 52 with fork PR 58 merged in (p52rbf),
#            builds alternating.
# With GCC 14 or later as the C compiler, rbrepro, srcacq and three parallel-ml-bench programs need
# -cc-opt -Wno-error=incompatible-pointer-types (upstream issue 283: GCC 14 rejects a pointer compare-and-swap in
# c-chunk.h); it is passed everywhere, and changes nothing in the read path.
# Usage: ./run.sh    Settings: PARTS ("compile witness vibe scan 287"), RUNS (witness runs per build, 5), PROCS (2),
#   WIT_ARGS ("wit 200 5000"), SRUNS (issue 287's runs per row, 8), JOBS (scan compiles at once; default: cores, at
#   most 4), PROGS (scan: program names, space-separated; default all), CGS ("c clang vibe"), EX_SRC (an examples/
#   folder; default the build's src/examples), and those of common/lib.sh.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
PARTS=${PARTS:-compile witness vibe scan}   # TEMPORARY (tmp-rbrebase): 287 left out, its builds are on ad125186b
part() { case " $PARTS " in *" $1 "*) return 0 ;; esac; return 1; }
RUNS=${RUNS:-5}
PROCS=${PROCS:-2}
WIT_ARGS=${WIT_ARGS:-wit 200 5000}
SRUNS=${SRUNS:-8}
NAMES="main fix"
bld() { case $1 in main) echo up-1011 ;; fix) echo rb59 ;; esac; }   # TEMPORARY (tmp-rbrebase)
CC=(-cc-opt -Wno-error=incompatible-pointer-types)
case $(uname -m) in x86_64|amd64) VIBE=vibe-amd64; ARCH=x86_64 ;; *) VIBE=vibe-arm64; ARCH=arm64 ;; esac

ev_init rb-fastpath "Read barrier fast path: the header test ahead of the field load (main) and the acquire field load (fork PR 58)"

# skips ROW: the skip counts of ROW's runs, "S of R (C confirmed)", one per run
skips() {
  local pat; pat=$(echo "$1" | tr -c 'A-Za-z0-9._\n-' '_')
  for f in "$EV_O"/runs/"$pat".*.txt; do
    [ -r "$f" ] && sed -n 's/^rbrepro .*: rounds \([0-9]*\) skips \([0-9]*\) confirmed \([0-9]*\) .*/\2 of \1 (\3 confirmed)/p' "$f"
  done | tr '\n' ';' | sed 's/;$//; s/;/; /g'
}

# classify OBJDUMP_L C_FILE: for each copy of the reader's loop in C_FILE (a line adding 0x67932 = 424242), the fast
# path just before it: the header test "Word64_andb (O(Word64, B, -8), 0x40000000)" and, on the line before it, the
# field load (main: "= O(Objptr, B, 0);", the fix: "CPointer_loadObjptrAcquire (&(O(Objptr, B, 0)))"). In the
# disassembly with line numbers, the candidates are the instructions attributed to those two C lines, to the next
# few (the shift and the test), or to code inlined from them (a header's line right after them). The header access
# is the candidate that reads a register at offset -8 or -5; the field load is the instruction within 16 of it that
# loads from that register at offset 0 ("[xN]" or "(%reg)"); an arm64 ldp at offset -8 loads both words at once.
# Prints one line per copy: the order and the instructions.
classify() {
  local dis=$1 c=$2
  awk -v cname="$(basename "$c")" '
    function pad(h) { h = tolower(h); while (length(h) < 16) h = "0" h; return "x" h }
    FNR == NR {
      line[FNR] = $0
      if ($0 ~ /0x67932ull/) marks[++nm] = FNR
      next
    }
    FNR == 1 {
      for (i = 1; i <= nm; i++) {
        for (l = marks[i]; l > 0 && l > marks[i] - 200; l--)
          if (line[l] ~ /Word64_andb \(O\(Word64, [A-Za-z]+\([^)]*\), -8\), \(Word64\)\(0x40000000ull\)\)/) break
        if (l > 1 && line[l - 1] ~ /(= O\(Objptr, [A-Za-z]+\([^)]*\), 0\);|CPointer_loadObjptrAcquire)/) { H[i] = l; F[i] = l - 1 }
        else { H[i] = 0; F[i] = 0 }
        if (i > 1 && H[i] == H[i - 1]) dup[i] = 1
      }
      cur = 0; lastc = 0
    }
    {
      if (match($0, /[A-Za-z0-9_.-]+\.[ch]:[0-9]+/)) {
        s = substr($0, RSTART, RLENGTH); f = s; sub(/:.*/, "", f); n = s; sub(/.*:/, "", n)
        if (f == cname) { cur = n + 0; lastc = cur } else cur = -1
        next
      }
      if ($0 !~ /^ *[0-9a-f]+:/) next
      ni++
      addr[ni] = $1; sub(/:$/, "", addr[ni])
      ins[ni] = $0; sub(/^ *[0-9a-f]+:[ \t]*/, "", ins[ni]); gsub(/[ \t]+/, " ", ins[ni])
      at[ni] = lastc
    }
    END {
      k = 0
      for (i = 1; i <= nm; i++) {
        if (dup[i]) continue
        k++
        if (F[i] == 0) { printf "copy %d: fast path not found in the C\n", k; continue }
        hj = 0; base = ""
        for (j = 1; j <= ni && !hj; j++) {
          if (at[j] < F[i] || at[j] > H[i] + 4) continue
          t = ins[j]
          if (match(t, /\[x[0-9]+, #-(0x)?[58]\]/)) { base = substr(t, RSTART + 1, RLENGTH - 2); sub(/,.*/, "", base); hj = j }
          else if (match(t, /-0x[58]\(%r[0-9a-z]+\)/)) { base = substr(t, RSTART, RLENGTH); sub(/^[^(]*\(/, "", base); sub(/\).*/, "", base); hj = j }
        }
        if (!hj) { printf "copy %d (C lines %d-%d): header access not found\n", k, F[i], H[i]; continue }
        if (ins[hj] ~ /^ldp / && ins[hj] ~ /#-(0x)?8\]/) {
          printf "copy %d (C lines %d-%d): one load (ldp): \"%s\" at %s\n", k, F[i], H[i], ins[hj], addr[hj]; continue
        }
        fj = 0
        for (d = 1; d <= 16 && !fj; d++) {
          for (sgn = -1; sgn <= 1 && !fj; sgn += 2) {
            j = hj + sgn * d
            if (j < 1 || j > ni) continue
            t = ins[j]
            if (index(t, "[" base "]") && t ~ /^ld/) fj = j
            else if (t ~ /^mov/ && index(t, " (" base "),")) fj = j
          }
        }
        if (!fj) { printf "copy %d (C lines %d-%d): field load near the header access (%s at %s) not found\n", k, F[i], H[i], ins[hj], addr[hj]; continue }
        o = (pad(addr[fj]) < pad(addr[hj])) ? "field first" : "header first"
        m = ins[fj]; sub(/ .*/, "", m)
        printf "copy %d (C lines %d-%d): %s (%s): field \"%s\" at %s, header \"%s\" at %s\n", k, F[i], H[i], o, m, ins[fj], addr[fj], ins[hj], addr[hj]
      }
    }' "$c" "$dis"
}

# what each platform's earlier runs gave (the "Expected" column)
exp_compile() {  # BUILD LEVEL
  case $1/$EV_PLATFORM/$2 in
    main/linux-x86_64/*) echo "header first (GCC 15.2, CI 2026-12-02 and 2026-12-05)" ;;
    main/linux-aarch64/O1) echo "field first, plain ldr (GCC 13.3, CI 2026-12-02 and 2026-12-05)" ;;
    main/linux-aarch64/O2) echo "one ldp: both words in one instruction, unordered (GCC 13.3, CI 2026-12-05)" ;;
    main/darwin-*) echo "field first, plain ldr (Apple clang, the owner's Mac; in rbrepro's loop clang puts the header first)" ;;
    fix/*) echo "field first, with an acquire load (x86-64 mov, arm64 ldar or ldapr)" ;;
    *) echo "-" ;;
  esac
}
exp_witness() {
  case $1/$EV_PLATFORM in
    main/linux-x86_64) echo "skips in every run: 1,128-1,447 per 10^6 rounds (CI 2026-12-02, 3 runs), 6,041-6,944 (CI 2026-12-05, 5 runs)" ;;
    main/linux-aarch64) echo "no skip (8 runs, CI 2026-12-02 and 2026-12-05: GCC 13 loads the field first)" ;;
    main/darwin-*) echo "skips at procs 2 on the owner's Mac (Apple clang -O1 puts the header first in this loop): 8-14 per 10^6 rounds" ;;
    fix/*) echo "no skip" ;;
    *) echo "-" ;;
  esac
}

if part compile; then
  cc_ver=""
  for b in $NAMES; do
    M=$(ev_mpl "$(bld $b)") || exit 1
    for opt in O1 O2; do
      d=$EV_O/compile-$b-$opt; mkdir -p "$d"; cp "$HERE/rbmp.sml" "$HERE/rbmp.mlb" "$d/"
      flags=(-detect-entanglement true -keep g -keep o -verbose 2 -cc-opt -g)
      [ "$opt" = O2 ] && flags+=(-cc-opt -O2)
      EV_LOCKED=0 EV_CWD=$d ev_exec "$d/compile.log" "$M" "${flags[@]}" -output rbmp rbmp.mlb
      row="compile: $b, rbmp, -$opt$([ "$opt" = O1 ] && echo " (MPL's default)")"
      if [ "$EV_STATUS" != exit ] || [ "$EV_RC" != 0 ]; then
        ev_row_text "$row" "compile failed (rc $EV_RC; compile-$b-$opt/compile.log)" "$(exp_compile $b $opt)"; continue
      fi
      [ -n "$cc_ver" ] || cc_ver=$(sed -n 's/^ *\([^ ]*\) -c .*/\1/p' "$d/compile.log" | head -1)
      res=""
      for c in "$d"/rbmp.*.c; do
        grep -q '0x67932ull' "$c" || continue
        o=${c%.c}.o
        objdump -d -l --no-show-raw-insn "$o" > "${o%.o}.dis" 2>/dev/null || objdump -d -l "$o" > "${o%.o}.dis"
        r=$(classify "${o%.o}.dis" "$c")
        echo "$r" >> "$d/order.txt"
        res="$res${res:+; }$(echo "$r" | sed 's/ (C lines[^)]*)//; s/: field ".*//; s/: ".*//' | tr '\n' ',' | sed 's/,$//; s/,/, /g')"
      done
      ev_row_text "$row" "${res:-reader loop not found}" "$(exp_compile $b $opt)"
      mkdir -p "$EV_O/runs/compile-$b-$opt"
      cp "$d"/order.txt "$d"/rbmp.*.dis "$d"/compile.log "$EV_O/runs/compile-$b-$opt/" 2>/dev/null
      for c in "$d"/rbmp.*.c; do grep -q '0x67932ull' "$c" && cp "$c" "$EV_O/runs/compile-$b-$opt/"; done
    done
  done
  ccv=$(${cc_ver:-cc} --version 2>/dev/null | head -1)
  ev_note "compile: the C compiler MPL called: \`${cc_ver:-?}\` ($ccv); the instructions per copy of the reader's loop are in runs/compile-BUILD-LEVEL/order.txt, the disassembly with line numbers in rbmp.*.dis."
fi

if part witness; then
  for b in $NAMES; do
    M=$(ev_mpl "$(bld $b)") || exit 1
    ev_compile "$M" "rbrepro.$b" "$HERE/rbrepro.mlb" -detect-entanglement true "${CC[@]}" || exit 1
  done
  # shellcheck disable=SC2086
  for i in $(seq 1 "$RUNS"); do for b in $NAMES; do
    ev_run "witness: $b, procs $PROCS" ' skips 0 confirmed 0 ' "$EV_O/bin/rbrepro.$b" @mpl procs "$PROCS" -- $WIT_ARGS
  done; done
  for b in $NAMES; do
    ev_row "witness: $b, procs $PROCS" "$(exp_witness $b)"
    s=$(skips "witness: $b, procs $PROCS")
    ev_row_text "skips per run (witness): $b" "${s:-none read}" "-"
  done
  ev_note "witness: \`rbrepro $WIT_ARGS\` (10^6 rounds per run). A skip is a round where READER's \`!r\` returned WRITER's new object without the barrier's entangled path (the entanglement count didn't move), while a later read of the same ref counted one; a run with a skip is \"wrong\"."
fi

if part vibe; then
  for b in $NAMES; do
    M=$(ev_mpl "$(bld $b)") || exit 1
    ev_compile "$M" "rbrepro.$b.vibe" "$HERE/rbrepro.mlb" -codegen $VIBE -detect-entanglement true || { ev_row_text "vibe: $b, $VIBE, compile" "failed" "compiles"; continue; }
    d=$EV_O/vibe-asm-$b; mkdir -p "$d"; cp "$HERE/rbmp.sml" "$HERE/rbmp.mlb" "$d/"
    EV_LOCKED=0 EV_CWD=$d ev_exec "$d/compile.log" "$M" -codegen $VIBE -detect-entanglement true -keep g -output rbmp rbmp.mlb
    n=$(cat "$d"/rbmp.*.s 2>/dev/null | grep -c -E '^[[:space:]]*ldar[[:space:]]')
    ev_row_text "vibe: $b, $VIBE, ldar instructions in rbmp's assembly" "${n:-?}" \
      "$(if [ $b = main ]; then echo 0; elif [ $ARCH = arm64 ]; then echo "one per fast path (159 on Linux aarch64, CI 2026-12-05)"; else echo "0 (x86-64: a plain mov, kept in order by x86-TSO)"; fi)"
    mkdir -p "$EV_O/runs/vibe-asm-$b"; cp "$d"/rbmp.*.s "$d/compile.log" "$EV_O/runs/vibe-asm-$b/" 2>/dev/null
  done
  # shellcheck disable=SC2086
  for i in $(seq 1 "$RUNS"); do for b in $NAMES; do
    [ -x "$EV_O/bin/rbrepro.$b.vibe" ] && ev_run "vibe witness: $b, $VIBE, procs $PROCS" ' skips 0 confirmed 0 ' "$EV_O/bin/rbrepro.$b.vibe" @mpl procs "$PROCS" -- $WIT_ARGS
  done; done
  for b in $NAMES; do
    ev_row "vibe witness: $b, $VIBE, procs $PROCS" "$(if [ $b = fix ]; then echo "no skip"; elif [ $ARCH = x86_64 ]; then echo "no skip (field first in all 159 fast paths of rbmp; 5 runs, CI 2026-12-05)"; else echo "no skip seen (field first, plain ldr: only the processor can reorder; 0 in 5 runs on Linux aarch64, 0 in 30 on the owner's Mac)"; fi)"
    s=$(skips "vibe witness: $b, $VIBE, procs $PROCS")
    ev_row_text "skips per run (vibe witness): $b" "${s:-none read}" "-"
  done
fi

if part scan; then
  PML_URL=https://github.com/MPLLang/parallel-ml-bench
  PML_REV=342bfd3bc66719cc777931ac99b66a2d31cd2492
  LIB_URL=https://github.com/mpllang/mpllib
  LIB_REV=6cfabda8fd78ffc8d9739abc456a7009bebb50a9
  EXAMPLES="coins dedup dmm fib msort nn nqueens primes random ray reverb seam-carve tokens"
  BENCHES="bfs-tree-entangled dedup-entangled bfs bignum-add centrality delaunay dense-matmul grep integrate linefit
low-d-decomp max-indep-set mcss msort-strings nearest-nbrs ocaml-binarytrees5 ocaml-game-of-life primes quickhull
raytracer suffix-array tinykaboom triangle-count wc"
  c=$(ev_cores); JOBS=${JOBS:-$([ "$c" -gt 4 ] && echo 4 || echo "$c")}
  # MPL's examples: the build's src/examples (common/build.sh keeps them), or beside a compiler given by the caller
  M=$(ev_mpl "$(bld main)") || exit 1   # TEMPORARY (tmp-rbrebase): was ad12
  bd=$(cd "$(dirname "$M")/.." && pwd)
  EXD=${EX_SRC:-}
  if [ -z "$EXD" ]; then
    if [ -d "$bd/src/examples/src" ]; then EXD=$bd/src/examples; elif [ -d "$bd/../examples/src" ]; then EXD=$(cd "$bd/../examples" && pwd); fi
  fi
  [ -n "$EXD" ] || { ev_say "scan: no examples/ for ad12; set EX_SRC"; EXAMPLES=""; }

  S=$EV_O/src; mkdir -p "$S"
  fetch() {  # URL REV DIR
    mkdir -p "$3" && git -C "$3" init -q && git -C "$3" fetch -q --depth 1 "$1" "$2" && git -C "$3" checkout -q FETCH_HEAD
  }
  fetch "$PML_URL" "$PML_REV" "$S/pml" || { ev_say "could not fetch parallel-ml-bench"; BENCHES=""; }
  # mpllib as smlpkg installs it (lib/github.com/mpllang/mpllib), with one change: MPL.GC.internalBytesReclaimed is
  # gone from MPL's basis at ad125186b, so its stats line prints "n/a"
  if [ -n "$BENCHES" ]; then
    if fetch "$LIB_URL" "$LIB_REV" "$S/mpllib"; then
      L=$S/pml/mpl/lib/github.com/mpllang; mkdir -p "$L" && cp -R "$S/mpllib/lib/github.com/mpllang/mpllib" "$L/"
      sed -i.orig 's/(LargeInt.toString o MPL.GC.internalBytesReclaimed)/(fn () => "n\/a")/' "$L/mpllib/compat/mpl.sml"
    else ev_say "could not fetch mpllib"; BENCHES=""; fi
  fi
  progs() {  # NAME MLB, one per line
    local n
    for n in $EXAMPLES; do echo "ex-$n $EXD/src/$n/sources.mlb"; done
    for n in $BENCHES; do echo "pml-$n $S/pml/mpl/bench/$n/$n.mlb"; done
  }
  want() { [ -z "${PROGS:-}" ] && return 0; case " $PROGS " in *" $1 "*) return 0 ;; esac; return 1; }
  cgs=""
  for cg in ${CGS:-c clang vibe}; do
    case $cg in
      clang) [ "$(uname -s)" = Linux ] && command -v clang >/dev/null 2>&1 && cgs="$cgs clang" ;;
      *) cgs="$cgs $cg" ;;
    esac
  done

  D=$EV_O/scan
  one() {  # KEY CG NAME MLB
    local key=$1 cg=$2 name=$3 mlb=$4 d=$EV_O/scan/$1-$2/$3 fl=() objs n
    mkdir -p "$d"
    case $cg in c) fl=("${CC[@]}") ;; clang) fl=(-cc clang "${CC[@]}") ;; vibe) fl=(-codegen "$VIBE") ;; esac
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
    # the fast paths counted independently: in the generated C (the fix: CPointer_loadObjptrAcquire calls; main:
    # the header tests), or in the native assembly (header tests of 0x40000000; arm64 with the fix: ldar)
    if [ "$cg" = vibe ]; then
      n=$(cat "$d/$name".[0-9]*.s 2>/dev/null | grep -c -E '(#0x40000000|\$1073741824|\$0x40000000)([^0-9a-fx]|$)')
      [ "$key" = "$(bld fix)" ] && [ $ARCH = arm64 ] && n=$(grep -c -E '[[:space:]]ldar[[:space:]]' "$d/$name.odis")
    elif [ "$key" = "$(bld fix)" ]; then
      n=$(cat "$d/$name".[0-9]*.c 2>/dev/null | grep -c 'CPointer_loadObjptrAcquire (')
    else
      n=$(cat "$d/$name".[0-9]*.c 2>/dev/null | grep -c -E 'Word64_andb \(O\(Word64, .*, -8\), (\(Word64\)\()?0x40000000')
    fi
    echo "$n" > "$d/truth"
    echo ok > "$d/status"
    rm -f "$d/$name" "$d"/*.o   # the executable and objects: large, and the disassembly has what is checked
  }

  for b in $NAMES; do
    key=$(bld $b)
    M=$(ev_mpl "$key") || exit 1
    for cg in $cgs; do
      t0=$(date +%s)
      while read -r name mlb; do
        want "$name" || continue
        one "$key" "$cg" "$name" "$mlb" < /dev/null &
        while [ "$(jobs -rp | wc -l)" -ge "$JOBS" ]; do wait -n 2>/dev/null || sleep 1; done
      done < <(progs)
      wait
      cgname=$([ "$cg" = vibe ] && echo "$VIBE" || echo "$cg")
      # totals over the programs: classes, truth, failures
      python3 - "$D/$key-$cg" "$ARCH" > "$D/$key-$cg.total" <<'EOF'
import os, re, sys
from collections import Counter
d, arch = sys.argv[1], sys.argv[2]
cls, truth, progs, fails, under = Counter(), 0, 0, [], []
for name in sorted(os.listdir(d)) if os.path.isdir(d) else []:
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
      case $b/$EV_PLATFORM/$cg in
        main/linux-x86_64/c) e="header first in 10,324 of 10,332 (GCC 15.2, CI 2026-12-05, this checker rerun on its disassembly)" ;;
        main/linux-x86_64/clang) e="header first in 8,455 of 10,119 found (clang 21.1, CI 2026-12-05, this checker rerun on its disassembly)" ;;
        main/linux-x86_64/vibe) e="unordered 0 of 10,332: field first in every fast path, kept in order by x86-TSO" ;;
        main/linux-aarch64/c) e="unordered 10,337 of 10,337: field first, plain ldr (GCC 13.3, CI 2026-12-05)" ;;
        main/linux-aarch64/clang) e="unordered 10,123 of 10,123 found: 9,187 header first, the rest plain ldr (clang 18.1)" ;;
        main/*/vibe) e="unordered 10,337 of 10,337: field first, plain ldr" ;;
        main/darwin-*/c) e="unordered 10,120 of 10,120 found: 7,647 header first, the rest plain ldr (Apple clang 21, CI 2026-12-05)" ;;
        fix/*) e="unordered 0: every fast path field first with an acquire load (x86-64: FIELD_FIRST or FIELD_FIRST_PATHS), a few ACQ_FIRST_UNMATCHED on arm64" ;;
        *) e="-" ;;
      esac
      ev_row_text "scan: $b, $cgname, fast paths" "unordered $unord of $found found (truth $truth) in $np programs: ${classes:-none}${under:+; found below truth: $under} ($(( $(date +%s) - t0 )) s)" "$e"
      ev_row_text "scan: $b, $cgname, compile failures" "$nf${failed:+ ($failed)}" "0"
    done
  done

  # keep the small files: per program the checker's output, the listing, the truth and the compile log
  for d in "$D"/*/*/; do
    [ -d "$d" ] || continue
    r=$EV_O/runs/scan/${d#"$D"/}; mkdir -p "$r"
    cp "$d"/check.txt "$d"/listing.txt "$d"/truth "$d"/status "$d"/compile.log "$d"/odis.gz "$r" 2>/dev/null
  done
  cp "$D"/*.total "$EV_O/runs/scan/" 2>/dev/null
  ccv=$(cc --version 2>/dev/null | head -1); clv=$(clang --version 2>/dev/null | head -1)
  ev_note "scan: cc is \`${ccv:-?}\`$([ -n "$clv" ] && echo "; clang is \`$clv\`"); objdump is \`$(objdump --version 2>/dev/null | head -1)\`; $JOBS compiles at once. Programs: MPL's examples at ad125186b (the build's src/examples) and parallel-ml-bench ${PML_REV:0:9} (mpllib ${LIB_REV:0:9}). Unordered = HEADER_FIRST + LDP, and PLAIN_FIELD_FIRST on arm64 (x86-64 keeps loads in order). \"Truth\" counts the fast paths in the generated C or assembly; fewer found means the C compiler merged or removed whole fast paths. Per program: runs/scan/BUILD-CG/NAME/ (check.txt, listing.txt with 8 instructions before each HEADER_FIRST or ACQ_FIRST_UNMATCHED case, truth, compile.log; on x86-64 the disassembly, odis.gz)."
fi

if part 287; then
  EV_TLIMIT=300
  for b in p52 p52rbf; do
    m=$(ev_mpl $b) || exit 1
    ev_compile "$m" "srcacq.$b" "$HERE/../src-acq/srcacq.mlb" -detect-entanglement true "${CC[@]}" || exit 1
  done
  A="arr 10 5000 700 1000 1 8 0 0"
  lab() { [ $1 = p52 ] && echo "p52" || echo "p52+fix"; }
  # shellcheck disable=SC2086
  for i in $(seq 1 "$SRUNS"); do for p in 4 8; do for b in p52 p52rbf; do
    ev_run "issue 287's program: $(lab $b), procs $p" '^srcacq .* ok$' "$EV_O/bin/srcacq.$b" @mpl procs "$p" -- $A
  done; done; done
  for p in 4 8; do
    if [ "$EV_PLATFORM" = linux-x86_64 ]; then e="wrong in some runs: 2 of 8 at each procs (CI 2026-12-05); 0 of 15 at procs 8 with -cc-opt -fno-tree-sink (../src-acq/)"
    else e="right (Linux aarch64 8 of 8 at each procs, CI 2026-12-05)"; fi
    ev_row "issue 287's program: p52, procs $p" "$e"
    ev_row "issue 287's program: p52+fix, procs $p" "right (x86-64 and aarch64 8 of 8 at each procs, CI 2026-12-05)"
  done
  EV_TLIMIT=120
fi

ev_note "Builds (TEMPORARY, branch tmp-rbrebase): main = upstream 10112587c (up-1011); fix = fix-rb-fastpath-release 254e24b25 merged onto 10112587c (rb59: fork PR 58's acquire field load + fork PR 59's release store, as the two upstream PRs will be)."
ev_finish
