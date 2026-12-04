#!/bin/zsh
# Runs a1word.c's configurations under GenMC v0.20.0 (rc11, tso, arm8, imm), one GenMC run per configuration and
# model, and writes one line per run to out/summary.txt (full output: out/MODEL-NAME.out.txt).
#   zsh run.sh            (on this machine, submit the script itself as one light job:
#                          heavy-run --light --cores 1 --est "0 h 5 min +/- 0 h 5 min" a1word/genmc zsh run.sh)
# Environment: GENMC (default ~/.local/bin/genmc), A1W_TIMEOUT per run (default 5m; needs timeout or gtimeout).
# Under tso, arm8 and imm the plain accesses are relaxed atomics (-DHW): see a1word.c's header.
# expect: ok = no error expected; err = an error expected; ? = the question asked; a/b/c/d = rc11/tso/arm8/imm.
# Expectations corrected after the first run (2026-12-03): GenMC's imm does not order a relaxed load before a load
# whose address depends on it (dep-calibration.c, run at the end: imm fails like rc11, arm8 and tso do not), so every
# row whose reader follows a forwarding pointer with a relaxed or plain load, or reads the copy through a relaxed
# store into r's field, fails under imm as under rc11. They were first expected to pass under imm.
set -u
zmodload zsh/datetime
cd "${0:A:h}"
genmc=${GENMC:-$HOME/.local/bin/genmc}
tmo=()
for t in timeout gtimeout; do
  if command -v $t >/dev/null; then tmo=($t ${A1W_TIMEOUT:-5m}); break; fi
done
mkdir -p out
: >out/summary.txt
models=(rc11 tso arm8 imm)
ASIS="-DRH_PLAIN -DCH_PLAIN -DFS_PLAIN"
# name | expect | -D flags
configs=(
"main-287|err|-DCLEAR"
"main-root|err|-DCLEAR -DROOT"
"main-keep|ok|-DROOT"
"fix-287|ok|-DFIX -DCLEAR"
"fix-root|ok|-DFIX -DCLEAR -DROOT"
"fix-keep|ok|-DFIX -DROOT"
"fix-keep-noroot|ok|-DFIX"
"fix-asis-287|ok|-DFIX -DCLEAR $ASIS"
"fix-asis-root|ok|-DFIX -DCLEAR -DROOT $ASIS"
"fix-asis-keep|err/ok/ok/err|-DFIX -DROOT $ASIS"
"main-asis-keep|err/ok/ok/err|-DROOT $ASIS"
"fix-rh-plain|err/ok/ok/err|-DFIX -DRH_PLAIN"
"fix-rh-rlx|err/ok/ok/err|-DFIX -DRH_RLX"
"fix-rh-rlx-cp-rlx|err/ok/ok/err|-DFIX -DRH_RLX -DCP_RLX"
"fix-ch-plain|err/ok/ok/ok|-DFIX -DCH_PLAIN"
"fix-fs-rlx|err/ok/ok/err|-DFIX -DFS_RLX"
"fix-fs-plain|err/ok/ok/err|-DFIX -DFS_PLAIN"
"fix-keep-rh-rlx-root|err/ok/ok/err|-DFIX -DROOT -DRH_RLX"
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
      print -r -- "# genmc --$m --disable-estimation -- $flags ${hw[*]} a1word.c"
      $tmo "$genmc" --$m --disable-estimation -- ${=flags} $hw a1word.c 2>&1
      print -r -- "# exit $?"
    } >"$log" 2>&1
    t1=$EPOCHREALTIME
    rc=$(sed -n 's/^# exit //p' "$log" | tail -1)
    execs=$(sed -n 's/^Number of complete executions explored: \([0-9]*\).*/\1/p' "$log" | tail -1)
    blocked=$(sed -n 's/^Number of blocked executions seen: \([0-9]*\).*/\1/p' "$log" | tail -1)
    gtime=$(sed -n 's/^Total wall-clock time: \(.*\)$/\1/p' "$log" | tail -1)
    err=$(grep -m1 -E '^Error: |violation|race' "$log" | sed 's/^ *//')
    # the error's events: "Event (T, N) in graph" or "Event (T, N) conflicts with event (U, M)"
    where=""
    for ev in $(grep -m1 -E '^Event \(' "$log" | grep -oE '\([0-9]+, [0-9]+\)' | tr -d ' '); do
      l=$(grep -F "${ev/,/, }:" "$log" | grep -oE 'a1word\.c:[0-9]+' | head -1)
      where="$where ${ev}${l:+@$l}"
    done
    if [[ $rc == 124 ]]; then res=TIMEOUT
    elif [[ -n $err ]]; then res=ERROR
    elif [[ -n $execs ]]; then res=no-error
    else res=FAILED
    fi
    verdict=
    if [[ $exp == ok && $res == no-error ]] || [[ $exp == err && $res == ERROR ]]; then verdict=as-expected
    elif [[ $exp == '?' ]]; then verdict=answer
    else verdict=UNEXPECTED
    fi
    printf '%-5s %-22s expect=%-3s %-8s %-11s execs=%-5s blocked=%-4s genmc=%-8s wall=%.2fs %s %s\n' \
      "$m" "$name" "$exp" "$res" "$verdict" "${execs:-?}" "${blocked:-0}" "${gtime:-?}" $((t1 - t0)) "${err:-}" "${where:-}" \
      >>out/summary.txt
  done
done
# calibration: message passing through an address dependency (dep-calibration.c's header)
: >out/calibration.txt
for fl in "" "-DACQ" "-DSTORE" "-DSTORE -DACQ"; do
  for m in "${models[@]}"; do
    r=$($tmo "$genmc" --$m --disable-estimation -- ${=fl} dep-calibration.c 2>&1 | grep -E '^No errors|violation|Number of complete' | tr '\n' ' ')
    printf '%-5s %-14s %s\n' $m "${fl:-relaxed}" "$r" >>out/calibration.txt
  done
done
cat out/summary.txt out/calibration.txt
