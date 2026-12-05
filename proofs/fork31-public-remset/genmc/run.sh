#!/bin/zsh
# Runs remset.c's configurations under GenMC v0.20.0 (rc11, tso, arm8, imm): one GenMC run per configuration and
# model, one line per run in out/summary-MODEL.txt (full output: out/MODEL-NAME.out.txt), all in out/summary.txt.
#   zsh run.sh [NAME-REGEX]      the four models run side by side (4 cores)
#   RS_SLOW=1 zsh run.sh         only the three-writer walk configurations (w-fix*nw3*), into out/summary-slow.txt
# Environment: GENMC (default: genmc), RS_TIMEOUT per run (default 15m; needs timeout or gtimeout),
#   RS_NTHREADS (GenMC's -nthreads).
# Under tso GenMC runs with -disable-ipr: with in-place revisiting it stops at its "unordered writes" warning
# (two relaxed stores to one word with no happens-before between them), which main's plain stores trigger.
# Under tso, arm8 and imm the plain accesses are relaxed atomics (-DHW): see remset.c's header.
# expect: ok = no error expected; err = an error expected; a/b/c/d = rc11/tso/arm8/imm.
set -u
zmodload zsh/datetime
cd "${0:A:h}"
only=${1:-.}
genmc=${GENMC:-genmc}
tmo=()
for t in timeout gtimeout; do
  if command -v $t >/dev/null; then tmo=($t ${RS_TIMEOUT:-15m}); break; fi
done
mkdir -p out
models=(rc11 tso arm8 imm)
E="-DNW=2 -DCAP=2"                               # entries: one published chunk, two writers
C="-DEMPTY -DNW=2 -DCAP=1"                       # chunks: an empty list, two writers, one slot per chunk
J="-DJOIN -DL2PRE -DNW=1 -DCAP=2 -DPRE=1 -DOBS -DTAIL30"   # a join appends list 2 (one chunk) while a writer stores
J2="-DJOIN -DNW=0 -DNW2=1 -DCAP=1 -DPRE=1"       # list 2's chunk is allocated by a concurrent writer
J3="-DJOIN -DNW=0 -DNW2=1 -DCAP=1 -DEMPTY"       # the same, into an empty list 1
W="-DNW=2 -DCAP=1 -DQCHK -DOBS -DTAIL30"         # the walk: one free slot, two writers, a successor appended
L="-DNW=1 -DCAP=2 -DTAIL30 -DLATE"               # a writer still storing after the walk's pop, and a private walk
# commit 1's entry orders with every pointer access of the list relaxed (main's pointers, without the entry race)
PTRS_RLX="-DFIRST_ST_RLX -DNEXT_ST_RLX -DLAST_ST_RLX -DAPP_ST_RLX -DNULL_ST_RLX -DW_FIRST_LD_RLX -DW_NEXT1_LD_RLX -DW_NEXT2_LD_RLX -DS_LAST_LD_RLX -DA_LAST_LD_RLX"
# name | expect | -D flags
configs=(
"e-main|err/ok/err/err|$E"
"e-main-rev|err|$E -DMEMCPY_REV"
"e-main-pop|err/ok/err/err|$E -DPOPWALK"
"e-fix|ok|-DFIX $E"
"e-fix-pop|ok|-DFIX $E -DPOPWALK"
"e-fix-nw3|ok|-DFIX -DNW=3 -DCAP=3"
"e-fix-ent-st-rlx|err/ok/err/err|-DFIX $E -DENT_ST_RLX"
"e-fix-ent-ld-rlx|err/ok/err/err|-DFIX $E -DENT_LD_RLX"
"c-main|err/ok/err/err|$C"
"c-fix|ok|-DFIX $C"
"c-fix-pop|ok|-DFIX $C -DPOPWALK"
"c-fix-ptrs-rlx|err/ok/err/err|-DFIX $C $PTRS_RLX"
"c-fix-first-st-rlx|ok|-DFIX $C -DFIRST_ST_RLX"
"c-fix-next-st-rlx|err/ok/err/err|-DFIX $C -DNEXT_ST_RLX"
"c-fix-last-st-rlx|err/ok/err/err|-DFIX $C -DLAST_ST_RLX"
"c-fix-w-first-ld-rlx|ok|-DFIX $C -DW_FIRST_LD_RLX"
"c-fix-w-next1-ld-rlx|ok|-DFIX $C -DW_NEXT1_LD_RLX"
"c-fix-w-next2-ld-rlx|err/ok/ok/err|-DFIX $C -DW_NEXT2_LD_RLX"
"c-fix-s-last-ld-rlx|err/ok/ok/err|-DFIX $C -DS_LAST_LD_RLX"
"c-fix-a-last-ld-rlx|ok|-DFIX $C -DA_LAST_LD_RLX"
"c-fix-pop-first-st-rlx|ok|-DFIX $C -DPOPWALK -DFIRST_ST_RLX"
"c-fix-pop-w-first-ld-rlx|ok|-DFIX $C -DPOPWALK -DW_FIRST_LD_RLX"
"c-fix-no156|ok|-DFIX $C -DNO_156"
"c-fix-no156-first-st-rlx|err/ok/err/err|-DFIX $C -DNO_156 -DFIRST_ST_RLX"
"c-fix-no156-w-first-ld-rlx|err/ok/ok/err|-DFIX $C -DNO_156 -DW_FIRST_LD_RLX"
"j-main|err|$J"
"j-fix|ok|-DFIX $J"
"j-fix-notail|ok|-DFIX ${J/ -DTAIL30/}"
"j-fix-cond-ret-first|err|-DFIX $J -DCOND_RET_FIRST"
"j-fix-app-next-first|err|-DFIX $J -DAPP_NEXT_FIRST"
"j-fix-w-next1-ld-rlx|err/ok/err/err|-DFIX $J -DW_NEXT1_LD_RLX"
"j-fix-app-st-rlx|err/ok/err/err|-DFIX $J -DAPP_ST_RLX"
"j-fix-null-st-rlx|ok|-DFIX $J -DNULL_ST_RLX"
"j2-main|err/ok/err/err|$J2"
"j2-fix|ok|-DFIX $J2"
"j2-fix-app-st-rlx|err/ok/ok/err|-DFIX $J2 -DAPP_ST_RLX"
"j2-fix-null-st-rlx|ok|-DFIX $J2 -DNULL_ST_RLX"
"j3-fix|ok|-DFIX $J3"
"j3-fix-app-st-rlx|ok|-DFIX $J3 -DAPP_ST_RLX"
"w-main|err|$W"
"w-main-p|err|${W/ -DQCHK/}"
"w-fix|ok|-DFIX $W"
"w-fix-notail|ok|-DFIX ${W/ -DTAIL30/}"
"w-fix-no-c3|err|-DFIX $W -DNO_C3"
"w-fix-no-c3-p|err|-DFIX ${W/ -DQCHK/} -DNO_C3"
"w-fix-w-next1-ld-rlx|err/ok/err/err|-DFIX $W -DW_NEXT1_LD_RLX"
"w-fix-pre1-cap2|ok|-DFIX -DNW=2 -DCAP=2 -DPRE=1 -DQCHK -DOBS -DTAIL30"
"late-main|err/ok/err/err|$L"
"late-fix|err/ok/err/err|-DFIX $L"
"w-fix-nw3|ok|-DFIX -DNW=3 -DCAP=1 -DQCHK -DOBS -DTAIL30"
"w-fix-empty-nw3|ok|-DFIX -DEMPTY -DNW=3 -DCAP=1 -DQCHK -DOBS -DTAIL30"
"w-fix-nw3-cap2|ok|-DFIX -DNW=3 -DCAP=2 -DQCHK -DOBS -DTAIL30"
)
run_model() {
  local m=$1
  local sum=out/summary${RS_SLOW:+-slow}-$m.txt
  : >$sum
  for cfg in "${configs[@]}"; do
    parts=("${(@s:|:)cfg}")
    name=$parts[1] expect=$parts[2] flags=$parts[3]
    [[ $name =~ $only ]] || continue
    if [[ $name == w-fix*nw3* ]]; then [[ -n ${RS_SLOW:-} ]] || continue; else [[ -z ${RS_SLOW:-} ]] || continue; fi
    exp=$expect
    if [[ $expect == */* ]]; then
      e=("${(@s:/:)expect}")
      case $m in rc11) exp=$e[1];; tso) exp=$e[2];; arm8) exp=$e[3];; imm) exp=$e[4];; esac
    fi
    hw=()
    [[ $m != rc11 ]] && hw=(-DHW)
    opts=(-disable-mm-detector --disable-estimation)
    [[ $m == tso ]] && opts+=(-disable-ipr)
    [[ -n ${RS_NTHREADS:-} ]] && opts+=(-nthreads=$RS_NTHREADS)
    log=out/$m-$name.out.txt
    t0=$EPOCHREALTIME
    {
      print -r -- "# genmc --$m ${opts[*]} -- $flags ${hw[*]} remset.c"
      $tmo "$genmc" --$m $opts -- ${=flags} $hw remset.c 2>&1
      print -r -- "# exit $?"
    } >"$log" 2>&1
    t1=$EPOCHREALTIME
    rc=$(sed -n 's/^# exit //p' "$log" | tail -1)
    execs=$(sed -n 's/^Number of complete executions explored: \([0-9]*\).*/\1/p' "$log" | tail -1)
    blocked=$(sed -n 's/^Number of blocked executions seen: \([0-9]*\).*/\1/p' "$log" | tail -1)
    err=$(grep -m1 -E '^Error: |violation|race|ERROR' "$log" | sed 's/^ *//')
    if [[ $rc == 124 ]]; then res=TIMEOUT
    elif [[ -n $err ]]; then res=ERROR
    elif grep -q '^No errors were detected' "$log"; then res=no-error
    else res=FAILED
    fi
    if [[ $exp == ok && $res == no-error ]] || [[ $exp == err && $res == ERROR ]]; then verdict=as-expected
    else verdict=UNEXPECTED
    fi
    printf '%-5s %-22s expect=%-3s %-8s %-11s execs=%-7s blocked=%-7s wall=%.2fs %s\n' \
      "$m" "$name" "$exp" "$res" "$verdict" "${execs:-?}" "${blocked:-0}" $((t1 - t0)) "${err:-}" \
      >>$sum
  done
}
for m in "${models[@]}"; do run_model $m & done
wait
all=out/summary${RS_SLOW:+-slow}.txt
cat out/summary${RS_SLOW:+-slow}-{rc11,tso,arm8,imm}.txt >$all
cat $all
print -r -- "runs: $(wc -l <$all | tr -d ' ')  as-expected: $(grep -c as-expected $all)  unexpected: $(grep -c UNEXPECTED $all)"
