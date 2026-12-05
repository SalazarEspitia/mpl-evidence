#!/bin/zsh
# Runs ccmerge.c's configurations under GenMC v0.20.0 (rc11, tso, arm8, imm), one GenMC run per configuration and
# model, and writes one line per run to out/summary.txt (full output: out/MODEL-NAME.out.txt).
#   zsh run.sh
# Environment: GENMC (default: genmc), F44_TIMEOUT per run (default 5m; needs timeout or gtimeout).
# Under tso, arm8 and imm the plain accesses are relaxed atomics (-DHW): see ccmerge.c's header.
# expect: ok = no error expected; err = an error expected; a/b/c/d = rc11/tso/arm8/imm.
# The expectations of fix-noacq (a witness: the fix without upstream PR 288's acquire) and fix-join-rlx (a "what
# if" row, like fix-ac-plain: one access of the code weakened) were set from the first run (2026-12-04):
# GenMC's "access to freed memory" is a happens-before check in every model (it reports an access that no
# happens-before path orders before the free, also under tso, where the hardware could not reorder them), and a
# relaxed read gives no such path.
set -u
zmodload zsh/datetime
cd "${0:A:h}"
genmc=${GENMC:-genmc}
tmo=()
for t in timeout gtimeout; do
  if command -v $t >/dev/null; then tmo=($t ${F44_TIMEOUT:-5m}); break; fi
done
mkdir -p out
: >out/summary.txt
models=(rc11 tso arm8 imm)
# name | expect | -D flags
configs=(
"main|err|"
"fix|ok|-DFIX"
"main-open|err|-DOPEN"
"fix-open|ok|-DFIX -DOPEN"
"main-noacq|err|-DNOACQ"
"fix-noacq|err|-DFIX -DNOACQ"
"fix-join-rlx|err/err/ok/err|-DFIX -DJOIN_RLX"
"fix-nojoin|err|-DFIX -DNOJOIN"
"fix-ac-plain|err/ok/ok/ok|-DFIX -DAC_PLAIN"
)
for cfg in "${configs[@]}"; do
  parts=("${(@s:|:)cfg}")
  name=$parts[1] expect=$parts[2] flags=$parts[3]
  for m in "${models[@]}"; do
    exp=$expect
    if [[ $expect == */* ]]; then
      e=("${(@s:/:)expect}")
      case $m in rc11) exp=$e[1];; tso) exp=$e[2];; arm8) exp=$e[3];; imm) exp=$e[4];; esac
    fi
    hw=()
    [[ $m != rc11 ]] && hw=(-DHW)
    log=out/$m-$name.out.txt
    t0=$EPOCHREALTIME
    {
      print -r -- "# genmc --$m --disable-estimation -- $flags ${hw[*]} ccmerge.c"
      $tmo "$genmc" --$m --disable-estimation -- ${=flags} $hw ccmerge.c 2>&1
      print -r -- "# exit $?"
    } >"$log" 2>&1
    t1=$EPOCHREALTIME
    rc=$(sed -n 's/^# exit //p' "$log" | tail -1)
    execs=$(sed -n 's/^Number of complete executions explored: \([0-9]*\).*/\1/p' "$log" | tail -1)
    blocked=$(sed -n 's/^Number of blocked executions seen: \([0-9]*\).*/\1/p' "$log" | tail -1)
    err=$(grep -m1 -E '^Error: |violation' "$log" | sed 's/^ *//')
    where=""
    for ev in $(grep -m1 -E '^Event \(' "$log" | grep -oE '\([0-9]+, [0-9]+\)' | tr -d ' '); do
      l=$(grep -F "${ev/,/, }:" "$log" | grep -oE 'ccmerge\.c:[0-9]+' | head -1)
      where="$where ${ev}${l:+@$l}"
    done
    if [[ $rc == 124 ]]; then res=TIMEOUT
    elif [[ -n $err ]]; then res=ERROR
    elif [[ -n $execs ]]; then res=no-error
    else res=FAILED
    fi
    verdict=UNEXPECTED
    if [[ $exp == ok && $res == no-error ]] || [[ $exp == err && $res == ERROR ]]; then verdict=as-expected; fi
    printf '%-5s %-14s expect=%-3s %-8s %-11s execs=%-5s blocked=%-4s wall=%.2fs %s %s\n' \
      "$m" "$name" "$exp" "$res" "$verdict" "${execs:-?}" "${blocked:-0}" $((t1 - t0)) "${err:-}" "${where:-}" \
      >>out/summary.txt
  done
done
cat out/summary.txt
