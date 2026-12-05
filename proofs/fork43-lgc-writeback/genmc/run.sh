#!/bin/zsh
# Runs wb.c's scenarios under GenMC v0.20.0 (rc11, tso, arm8, imm), one run per scenario and model; one line per
# run in out/summary.txt (full output: out/MODEL-NAME.out.txt). The recorded run is ../results/genmc-summary.txt.
#   zsh run.sh
# Environment: GENMC (default: genmc on the PATH), WB_TIMEOUT per run (default 5m; needs timeout or gtimeout),
# OUT the output folder (default out; the F1 repair's run of 2026-12-04 used OUT=out-f1).
# The *-mcasr-* rows and the *-site1 / *-w2 mcas rows were added 2026-12-04 for finding F1's repair (branch
# fix-cas-forwarded, fork PR 57; ../../../findings/cas-forwarded/).
# After an independent review of fix-cas-forwarded (2026-12-04, not published): the review's
# three rows on the earlier loop (fix-mcasr-both, fix-mcasr-raw-both, fix-mcas-raw-both), and the *-mcasf-* rows,
# the repair folded into fork PR 52's Assignable_casObjptr with its window (MCAS_FOLD), each at write-back site 2
# and site 1 (-site1). Run of that date: OUT=out-fold.
# expect: ok = no error; err = an error; a/b/c/d = rc11/tso/arm8/imm.
# main-aba was first expected ok under all four (first run, 2026-12-04); under rc11 and imm it fails like
# main-read, on the same assert (a reader that loads the copy's address from the field finds its header
# uninitialised: main publishes with a plain store). The expectation was corrected to err/ok/ok/err.
# main-mcas-hw was first expected err under all four (second run): under tso and arm8 it has no error (a swap
# that expects the value just read is done only when no write-back to that field is pending), and under rc11
# and imm it fails on that same publication assert. Corrected to err/ok/ok/err.
set -u
zmodload zsh/datetime
cd "${0:A:h}"
genmc=${GENMC:-genmc}
tmo=()
for t in timeout gtimeout; do
  if command -v $t >/dev/null; then tmo=($t ${WB_TIMEOUT:-5m}); break; fi
done
OUT=${OUT:-out}
mkdir -p $OUT
: >$OUT/summary.txt
models=(rc11 tso arm8 imm)
# name | expect | -D flags
configs=(
"main-store|err|-DSC_STORE"
"fix-store|ok|-DSC_STORE -DFIX"
"main-store-site1|err|-DSC_STORE -DTWO -DTGT2"
"fix-store-site1|ok|-DSC_STORE -DTWO -DTGT2 -DFIX"
"main-store2|err|-DSC_STORE2"
"fix-store2|ok|-DSC_STORE2 -DFIX"
"fix-store2-site1|ok|-DSC_STORE2 -DTWO -DTGT2 -DFIX"
"main-copyfield|err|-DSC_COPYFIELD -DRH_ACQ"
"fix-copyfield|ok|-DSC_COPYFIELD -DRH_ACQ -DFIX"
"fix-copyfield-rhplain|err/ok/ok/err|-DSC_COPYFIELD -DFIX"
"main-aba|err/ok/ok/err|-DSC_ABA -DRH_ACQ"
"fix-aba|ok|-DSC_ABA -DRH_ACQ -DFIX"
"fix-aba-two|ok|-DSC_ABA -DRH_ACQ -DTWO -DFIX"
"main-rawaba|err|-DSC_RAWABA"
"fix-rawaba|err|-DSC_RAWABA -DFIX"
"main-read|err/ok/ok/err|-DSC_READ"
"fix-read|ok|-DSC_READ -DFIX"
"fix-read-two|ok|-DSC_READ -DTWO -DFIX"
"fix-read-casrlx|err/ok/ok/err|-DSC_READ -DFIX -DCAS_RLX"
"fix-store-casrlx|ok|-DSC_STORE -DFIX -DCAS_RLX"
"main-help|ok|-DSC_HELP -DRH_ACQ"
"fix-help|ok|-DSC_HELP -DRH_ACQ -DFIX"
"fix-help-two|ok|-DSC_HELP -DRH_ACQ -DTWO -DFIX"
"main-mcas-hw|err/ok/ok/err|-DSC_MCAS -DMCAS_HW -DRH_ACQ"
"fix-mcas-hw|ok|-DSC_MCAS -DMCAS_HW -DRH_ACQ -DFIX"
"main-mcas-claim|err|-DSC_MCAS -DRH_ACQ"
"fix-mcas-claim|err|-DSC_MCAS -DRH_ACQ -DFIX"
"main-mcas-sole|err|-DSC_MCAS -DMCAS_SOLE -DRH_ACQ"
"fix-mcas-sole|err|-DSC_MCAS -DMCAS_SOLE -DRH_ACQ -DFIX"
"main-mcas-claim-site1|err|-DSC_MCAS -DRH_ACQ -DTWO -DTGT2"
"fix-mcas-claim-site1|err|-DSC_MCAS -DRH_ACQ -DTWO -DTGT2 -DFIX"
"main-mcasr-claim|err|-DSC_MCAS -DMCAS_RETRY -DRH_ACQ"
"main-mcasr-hw|err|-DSC_MCAS -DMCAS_RETRY -DMCAS_HW -DRH_ACQ"
"fix-mcasr-claim|ok|-DSC_MCAS -DMCAS_RETRY -DRH_ACQ -DFIX"
"fix-mcasr-sole|ok|-DSC_MCAS -DMCAS_RETRY -DMCAS_SOLE -DRH_ACQ -DFIX"
"fix-mcasr-hw|ok|-DSC_MCAS -DMCAS_RETRY -DMCAS_HW -DRH_ACQ -DFIX"
"fix-mcasr-claim-site1|ok|-DSC_MCAS -DMCAS_RETRY -DRH_ACQ -DTWO -DTGT2 -DFIX"
"fix-mcasr-sole-site1|ok|-DSC_MCAS -DMCAS_RETRY -DMCAS_SOLE -DRH_ACQ -DTWO -DTGT2 -DFIX"
"fix-mcasr-hw-site1|ok|-DSC_MCAS -DMCAS_RETRY -DMCAS_HW -DRH_ACQ -DTWO -DTGT2 -DFIX"
"fix-mcasr-w2|ok|-DSC_MCAS -DMCAS_RETRY -DMCAS_W2 -DRH_ACQ -DFIX"
"fix-mcasr-w2-site1|ok|-DSC_MCAS -DMCAS_RETRY -DMCAS_W2 -DRH_ACQ -DTWO -DTGT2 -DFIX"
"fix-mcas-w2|err|-DSC_MCAS -DMCAS_W2 -DRH_ACQ -DFIX"
"fix-mcasr-both|ok|-DSC_MCAS -DMCAS_RETRY -DMCAS_BOTH -DRH_ACQ -DFIX"
"fix-mcasr-raw-both|err|-DSC_MCAS -DMCAS_RETRY -DMCAS_BOTH -DMCAS_RAWREAD -DRH_ACQ -DFIX"
"fix-mcas-raw-both|err|-DSC_MCAS -DMCAS_BOTH -DMCAS_RAWREAD -DRH_ACQ -DFIX"
"fix-mcasf-claim|ok|-DSC_MCAS -DMCAS_FOLD -DRH_ACQ -DMCAS_C2 -DFIX"
"fix-mcasf-sole|ok|-DSC_MCAS -DMCAS_FOLD -DRH_ACQ -DMCAS_C2 -DMCAS_SOLE -DFIX"
"fix-mcasf-hw|ok|-DSC_MCAS -DMCAS_FOLD -DRH_ACQ -DMCAS_C2 -DMCAS_HW -DFIX"
"fix-mcasf-both|ok|-DSC_MCAS -DMCAS_FOLD -DRH_ACQ -DMCAS_C2 -DMCAS_BOTH -DFIX"
"fix-mcasf-w2|ok|-DSC_MCAS -DMCAS_FOLD -DRH_ACQ -DMCAS_C2 -DMCAS_W2 -DFIX"
"fix-mcasf-raw-both|ok|-DSC_MCAS -DMCAS_FOLD -DRH_ACQ -DMCAS_C2 -DMCAS_BOTH -DMCAS_RAWREAD -DFIX"
"fix-mcasf-raw-sole|err|-DSC_MCAS -DMCAS_FOLD -DRH_ACQ -DMCAS_C2 -DMCAS_SOLE -DMCAS_RAWREAD -DFIX"
"fix-mcasf-noc2-both|ok|-DSC_MCAS -DMCAS_FOLD -DRH_ACQ -DMCAS_BOTH -DFIX"
"fix-mcasf-noc2-raw-both|err|-DSC_MCAS -DMCAS_FOLD -DRH_ACQ -DMCAS_BOTH -DMCAS_RAWREAD -DFIX"
"main-mcasf-claim|err|-DSC_MCAS -DMCAS_FOLD -DRH_ACQ -DMCAS_C2"
"main-mcasf-hw|err|-DSC_MCAS -DMCAS_FOLD -DRH_ACQ -DMCAS_C2 -DMCAS_HW"
"fix-mcasf-claim-site1|ok|-DSC_MCAS -DMCAS_FOLD -DRH_ACQ -DMCAS_C2 -DTWO -DTGT2 -DFIX"
"fix-mcasf-sole-site1|ok|-DSC_MCAS -DMCAS_FOLD -DRH_ACQ -DMCAS_C2 -DMCAS_SOLE -DTWO -DTGT2 -DFIX"
"fix-mcasf-hw-site1|ok|-DSC_MCAS -DMCAS_FOLD -DRH_ACQ -DMCAS_C2 -DMCAS_HW -DTWO -DTGT2 -DFIX"
"fix-mcasf-both-site1|ok|-DSC_MCAS -DMCAS_FOLD -DRH_ACQ -DMCAS_C2 -DMCAS_BOTH -DTWO -DTGT2 -DFIX"
"fix-mcasf-w2-site1|ok|-DSC_MCAS -DMCAS_FOLD -DRH_ACQ -DMCAS_C2 -DMCAS_W2 -DTWO -DTGT2 -DFIX"
"fix-mcasf-raw-both-site1|ok|-DSC_MCAS -DMCAS_FOLD -DRH_ACQ -DMCAS_C2 -DMCAS_BOTH -DMCAS_RAWREAD -DTWO -DTGT2 -DFIX"
"fix-mcasf-raw-sole-site1|err|-DSC_MCAS -DMCAS_FOLD -DRH_ACQ -DMCAS_C2 -DMCAS_SOLE -DMCAS_RAWREAD -DTWO -DTGT2 -DFIX"
"fix-mcasf-noc2-both-site1|ok|-DSC_MCAS -DMCAS_FOLD -DRH_ACQ -DMCAS_BOTH -DTWO -DTGT2 -DFIX"
"fix-mcasf-noc2-raw-both-site1|err|-DSC_MCAS -DMCAS_FOLD -DRH_ACQ -DMCAS_BOTH -DMCAS_RAWREAD -DTWO -DTGT2 -DFIX"
"main-mcasf-claim-site1|err|-DSC_MCAS -DMCAS_FOLD -DRH_ACQ -DMCAS_C2 -DTWO -DTGT2"
"main-mcasf-hw-site1|err|-DSC_MCAS -DMCAS_FOLD -DRH_ACQ -DMCAS_C2 -DMCAS_HW -DTWO -DTGT2"
"main-store-na|err/-/-/-|-DSC_STORE -DPLAIN_NA"
"fix-store-na|err/-/-/-|-DSC_STORE -DPLAIN_NA -DFIX"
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
    [[ $exp == - ]] && continue
    log=$OUT/$m-$name.out.txt
    t0=$EPOCHREALTIME
    {
      print -r -- "# genmc --$m --disable-estimation -- $flags wb.c"
      $tmo "$genmc" --$m --disable-estimation -- ${=flags} wb.c 2>&1
      print -r -- "# exit $?"
    } >"$log" 2>&1
    t1=$EPOCHREALTIME
    rc=$(sed -n 's/^# exit //p' "$log" | tail -1)
    execs=$(sed -n 's/^Number of complete executions explored: \([0-9]*\).*/\1/p' "$log" | tail -1)
    err=$(grep -m1 -E '^Assertion violation|^Error: |race' "$log" | sed 's/^ *//')
    if [[ $rc == 124 ]]; then res=TIMEOUT
    elif [[ -n $err ]]; then res=ERROR
    elif [[ -n $execs ]]; then res=no-error
    else res=FAILED
    fi
    if [[ $exp == ok && $res == no-error ]] || [[ $exp == err && $res == ERROR ]]; then verdict=as-expected
    else verdict=UNEXPECTED
    fi
    printf '%-5s %-22s expect=%-3s %-8s %-11s execs=%-5s wall=%.2fs %s\n' \
      "$m" "$name" "$exp" "$res" "$verdict" "${execs:-?}" $((t1 - t0)) "${err:-}" >>$OUT/summary.txt
  done
done
cat $OUT/summary.txt
print -r -- "rows: $(wc -l <$OUT/summary.txt | tr -d ' '), as expected: $(grep -c as-expected $OUT/summary.txt), unexpected: $(grep -c UNEXPECTED $OUT/summary.txt)"
