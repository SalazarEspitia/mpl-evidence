#!/usr/bin/env bash
# TEMPORARY (branch tmp-rbacq): the read barrier fast path's acquire field load (fix-rb-fastpath-acquire faf05bc08,
# build acq) against upstream main ad125186b (build ad12, "main"). Programs from rb-fastpath-tmp/ (branch tmp-rbfast,
# 2026-12-01, copied unchanged).
#   compile  rbmp.sml compiled by each build with the runner's C compiler (-keep g -keep o; -cc-opt -g for the line
#            table), at MPL's default -O1 and at -O2: in the reader's loop, is the field loaded before or after the
#            header test, and with which instruction? One row per build and level.
#   witness  rbrepro.sml wit (10^6 rounds per run), builds alternating: rounds where READER got the new value
#            through the fast path without the barrier (a "skip", confirmed by a later barriered read).
#   vibe     the same witness with upstream's experimental native code generator (-codegen vibe-amd64 on x86-64,
#            vibe-arm64 on aarch64), on main and on the branch's second commit d0eca883a (build acq2, which adds the
#            primitive to both); rbmp's generated assembly kept, and its acquire loads (aarch64 ldar) counted.
# Usage: ./run.sh    Settings: PARTS ("vibe"; run 1 was "compile witness"), RUNS (witness runs per build, 5), PROCS (2), WIT_ARGS
#   ("wit 200 5000"), and those of common/lib.sh.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../common/lib.sh"
PARTS=${PARTS:-vibe}
part() { case " $PARTS " in *" $1 "*) return 0 ;; esac; return 1; }
RUNS=${RUNS:-5}
PROCS=${PROCS:-2}
WIT_ARGS=${WIT_ARGS:-wit 200 5000}
NAMES="main acq"
bld() { [ "$1" = main ] && echo ad12 || echo "$1"; }

ev_init rbacq-tmp "Read barrier fast path: the acquire field load against upstream main"

# classify OBJDUMP_L C_FILE: for each copy of the reader's loop in C_FILE (a line adding 0x67932 = 424242), the fast
# path just before it: the header test "Word64_andb (O(Word64, B, -8), 0x40000000)" and, on the line before it, the
# field load (main: "= O(Objptr, B, 0);", the branch: "CPointer_loadObjptrAcquire (&(O(Objptr, B, 0)))"). In the
# disassembly with line numbers, the candidates are the instructions attributed to those two C lines, to the next
# few (the shift and the test), or to code inlined from them (a header's line right after them). The header access is the candidate that reads a register at
# offset -8 or -5; the field load is the instruction within 16 of it that loads from that register at offset 0
# ("[xN]" or "(%reg)"). Prints one line per copy: the order and both instructions.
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

if part compile; then
  cc_ver=""
  for b in $NAMES; do
    M=$(ev_mpl "$(bld $b)") || exit 1
    for opt in O1 O2; do
      d=$EV_O/compile-$b-$opt; mkdir -p "$d"; cp "$HERE/rbmp.sml" "$HERE/rbmp.mlb" "$d/"
      flags=(-detect-entanglement true -keep g -keep o -verbose 2 -cc-opt -g)
      [ "$opt" = O2 ] && flags+=(-cc-opt -O2)
      EV_LOCKED=0 EV_CWD=$d ev_exec "$d/compile.log" "$M" "${flags[@]}" -output rbmp rbmp.mlb
      row="compile: $b, rbmp reader's fast path, -$opt$([ "$opt" = O1 ] && echo " (MPL's default)")"
      exp=$([ $b = main ] && echo "x86-64 GCC 15: header first (2026-12-01); aarch64 GCC 13 -O1: field first" || echo "field first, with an acquire load (x86-64 mov, aarch64 ldar or ldapr)")
      if [ "$EV_STATUS" != exit ] || [ "$EV_RC" != 0 ]; then
        ev_row_text "$row" "compile failed (rc $EV_RC; compile-$b-$opt/compile.log)" "$exp"; continue
      fi
      [ -n "$cc_ver" ] || cc_ver=$(sed -n 's/^ *\([^ ]*\) -c .*/\1/p' "$d/compile.log" | head -1)
      res=""
      for c in "$d"/rbmp.*.c; do
        grep -q '0x67932ull' "$c" || continue
        o=${c%.c}.o
        objdump -d -l --no-show-raw-insn "$o" > "${o%.o}.dis" 2>/dev/null || objdump -d -l "$o" > "${o%.o}.dis"
        r=$(classify "${o%.o}.dis" "$c")
        echo "$r" >> "$d/order.txt"
        res="$res${res:+; }$(echo "$r" | sed 's/ (C lines[^)]*)//; s/: field ".*//' | tr '\n' ',' | sed 's/,$//; s/,/, /g')"
      done
      ev_row_text "$row" "${res:-reader loop not found}" "$exp"
      mkdir -p "$EV_O/runs/compile-$b-$opt"
      cp "$d"/order.txt "$d"/rbmp.*.dis "$d"/compile.log "$EV_O/runs/compile-$b-$opt/" 2>/dev/null
      for c in "$d"/rbmp.*.c; do grep -q '0x67932ull' "$c" && cp "$c" "$EV_O/runs/compile-$b-$opt/"; done
    done
  done
  ccv=$(${cc_ver:-cc} --version 2>/dev/null | head -1)
  ev_note "compile: the C compiler MPL called: \`${cc_ver:-?}\` ($ccv); the instructions per copy are in compile-BUILD-LEVEL/order.txt, the disassembly with line numbers in rbmp.*.dis."
fi

if part witness; then
  # -Wno-error=incompatible-pointer-types: rbrepro's CAS control uses a pointer CAS, which GCC 14 and later reject
  # (upstream issue 283); the read path under test is unaffected
  for b in $NAMES; do
    M=$(ev_mpl "$(bld $b)") || exit 1
    ev_compile "$M" "rbrepro.$b" "$HERE/rbrepro.mlb" -detect-entanglement true -cc-opt -Wno-error=incompatible-pointer-types || exit 1
  done
  # shellcheck disable=SC2086
  for i in $(seq 1 "$RUNS"); do for b in $NAMES; do
    ev_run "witness: $b, rbrepro $WIT_ARGS, procs $PROCS" ' skips 0 confirmed 0 ' "$EV_O/bin/rbrepro.$b" @mpl procs "$PROCS" -- $WIT_ARGS
  done; done
  for b in $NAMES; do
    row="witness: $b, rbrepro $WIT_ARGS, procs $PROCS"
    ev_row "$row" "$([ $b = main ] && echo 'x86-64 (2026-12-01): 1,128-1,447 skips per 10^6 rounds in 3 runs; aarch64 0' || echo 'no skip')"
    pat=$(echo "$row" | tr -c 'A-Za-z0-9._\n-' '_')
    sk=$(for f in "$EV_O"/runs/"$pat".*.txt; do sed -n 's/^rbrepro .*: rounds \([0-9]*\) skips \([0-9]*\) confirmed \([0-9]*\) .*/\2 of \1 (\3 confirmed)/p' "$f"; done | tr '\n' ';' | sed 's/;$//; s/;/; /g')
    ev_row_text "witness: $b, skips per run" "${sk:-none read}" "-"
  done
  ev_note "witness: a skip is a round where READER's \`!r\` returned WRITER's new object without the barrier's entangled path (the entanglement count didn't move), while a later read of the same ref counted one."
fi
if part vibe; then
  case $(uname -m) in x86_64) cg=vibe-amd64 ;; *) cg=vibe-arm64 ;; esac
  for b in main acq2; do
    M=$(ev_mpl "$(bld $b)") || exit 1
    ev_compile "$M" "rbrepro.$b.vibe" "$HERE/rbrepro.mlb" -codegen $cg -detect-entanglement true || { ev_row_text "vibe: $b, compile" "failed" "compiles"; continue; }
    d=$EV_O/vibe-asm-$b; mkdir -p "$d"; cp "$HERE/rbmp.sml" "$HERE/rbmp.mlb" "$d/"
    EV_LOCKED=0 EV_CWD=$d ev_exec "$d/compile.log" "$M" -codegen $cg -detect-entanglement true -keep g -output rbmp rbmp.mlb
    n=$(cat "$d"/rbmp.*.s 2>/dev/null | grep -c -E '^[[:space:]]*ldar[[:space:]]')
    ev_row_text "vibe: $b, $cg, ldar instructions in rbmp's assembly" "${n:-?}" "$([ $b = main ] && echo 0 || echo 'aarch64: one per fast path; x86-64: 0 (a plain mov)')"
    mkdir -p "$EV_O/runs/vibe-asm-$b"; cp "$d"/rbmp.*.s "$d/compile.log" "$EV_O/runs/vibe-asm-$b/" 2>/dev/null
  done
  # shellcheck disable=SC2086
  for i in $(seq 1 "$RUNS"); do for b in main acq2; do
    [ -x "$EV_O/bin/rbrepro.$b.vibe" ] && ev_run "vibe: $b, $cg, rbrepro $WIT_ARGS, procs $PROCS" ' skips 0 confirmed 0 ' "$EV_O/bin/rbrepro.$b.vibe" @mpl procs "$PROCS" -- $WIT_ARGS
  done; done
  for b in main acq2; do
    row="vibe: $b, $cg, rbrepro $WIT_ARGS, procs $PROCS"
    ev_row "$row" "$([ $b = main ] && echo 'x86-64: as the C build if the load order is the same (unknown); aarch64: rare' || echo 'no skip')"
    pat=$(echo "$row" | tr -c 'A-Za-z0-9._\n-' '_')
    sk=$(for f in "$EV_O"/runs/"$pat".*.txt; do sed -n 's/^rbrepro .*: rounds \([0-9]*\) skips \([0-9]*\) confirmed \([0-9]*\) .*/\2 of \1 (\3 confirmed)/p' "$f"; done | tr '\n' ';' | sed 's/;$//; s/;/; /g')
    ev_row_text "vibe: $b, skips per run" "${sk:-none read}" "-"
  done
fi
ev_note "Builds: main = upstream ad125186b; acq = fix-rb-fastpath-acquire faf05bc08 (on ad125186b): the fast path's field load is an acquire load (CPointer_loadObjptrAcquire); acq2 = its second commit d0eca883a (the native code generators)."
ev_finish
