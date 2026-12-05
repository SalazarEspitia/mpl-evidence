#!/bin/zsh
# Runs walk.c's configurations under GenMC v0.20.0, one run per configuration and column, and writes one line
# per run to out/summary.txt (full output: out/COLUMN-NAME.out.txt).
#   zsh run.sh
# Environment: GENMC (default: genmc), F30_TIMEOUT per run (default 10m; needs timeout or gtimeout).
# Columns: rc11 (plain accesses are C non-atomic accesses: data races are reported), and rc11hw, tso, arm8, imm
# (-DHW: plain accesses are relaxed atomics). expect: ok / err, one per column when they differ (a/b/c/d/e).
set -u
zmodload zsh/datetime
cd "${0:A:h}"
genmc=${GENMC:-genmc}
tmo=()
for t in timeout gtimeout; do
  if command -v $t >/dev/null; then tmo=($t ${F30_TIMEOUT:-10m}); break; fi
done
mkdir -p out
: >out/summary.txt
cols=(rc11 rc11hw tso arm8 imm)
# name | expect (rc11/rc11hw/tso/arm8/imm) | -D flags
configs=(
"main|err|"
"main-nos1|err/err/ok/err/err|-DNO_S1"
"p273|err|-DP273"
"fix272|err/err/ok/err/err|-DFIX272"
"fix272-nohop|err/ok/ok/ok/ok|-DFIX272 -DNO_HOP"
"fix272-nohop-rlx|err/ok/ok/ok/ok|-DFIX272 -DNO_HOP -DCONT_RLX"
"both|ok|-DFIX272 -DP273"
"both-cont-rlx|ok|-DFIX272 -DP273 -DCONT_RLX"
"both-cont-plain|ok|-DFIX272 -DP273 -DCONT_PLAIN"
"both-nolock|err|-DFIX272 -DP273 -DNOLOCK"
"both-nolock-rlx|err|-DFIX272 -DP273 -DNOLOCK -DCONT_RLX"
)
bad=0
for cfg in "${configs[@]}"; do
  parts=("${(@s:|:)cfg}")
  name=$parts[1] expect=$parts[2] flags=$parts[3]
  ci=0
  for col in "${cols[@]}"; do
    ci=$((ci+1))
    exp=$expect
    if [[ $expect == */* ]]; then e=("${(@s:/:)expect}"); exp=$e[$ci]; fi
    m=$col hw=()
    [[ $col != rc11 ]] && hw=(-DHW)
    [[ $col == rc11hw ]] && m=rc11
    log=out/$col-$name.out.txt
    t0=$EPOCHREALTIME
    {
      print -r -- "# genmc --$m --disable-estimation -- $flags ${hw[*]} walk.c"
      $tmo "$genmc" --$m --disable-estimation -- ${=flags} $hw walk.c 2>&1
      print -r -- "# exit $?"
    } >"$log" 2>&1
    t1=$EPOCHREALTIME
    rc=$(sed -n 's/^# exit //p' "$log" | tail -1)
    execs=$(sed -n 's/^Number of complete executions explored: \([0-9]*\).*/\1/p' "$log" | tail -1)
    blocked=$(sed -n 's/^Number of blocked executions seen: \([0-9]*\).*/\1/p' "$log" | tail -1)
    err=$(grep -m1 -E '^Error: |violation|race' "$log" | sed 's/^ *//')
    where=$(grep -oE 'walk\.c:[0-9]+' "$log" | tail -1)
    if [[ $rc == 124 ]]; then res=TIMEOUT
    elif [[ -n $err ]]; then res=ERROR
    elif [[ -n $execs ]]; then res=no-error
    else res=FAILED
    fi
    if [[ $exp == ok && $res == no-error ]] || [[ $exp == err && $res == ERROR ]]; then verdict=as-expected
    else verdict=UNEXPECTED; bad=$((bad+1))
    fi
    printf '%-6s %-18s expect=%-3s %-8s %-11s execs=%-6s blocked=%-6s wall=%.2fs %s %s\n' \
      "$col" "$name" "$exp" "$res" "$verdict" "${execs:-?}" "${blocked:-0}" $((t1 - t0)) "${err:-}" "${where:-}" \
      >>out/summary.txt
  done
done
cat out/summary.txt
print "unexpected: $bad"
