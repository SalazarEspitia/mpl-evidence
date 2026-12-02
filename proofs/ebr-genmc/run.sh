#!/bin/zsh
# Runs the EBR models under GenMC, one run per configuration and memory model, and prints one line per run.
# GenMC's full output goes to out/MODEL-NAME.out.txt; summarize.sh prints the table from those logs.
#
#   zsh run.sh [MODELS] [NAME-REGEX]
#     MODELS: comma-separated, from rc11,tso,arm8 (default: all three)
#     NAME-REGEX: which configurations (default: every one outside the "slow" group)
#   Environment: GENMC (default: genmc), EBR_TIMEOUT (per run, default 12m; needs timeout or gtimeout),
#     EBR_SLOW=1 to include the three-processor configurations, EBR_NTHREADS (GenMC's --nthreads, default 1).
#
# Under rc11 the object words are plain, so GenMC's race detector checks that every use happens before the
# free. Under arm8 and tso they are relaxed atomics (-DATOMIC_FIELDS), since GenMC's -arm8 keeps plain stores
# in order (mp-calibration.c), and the asserts on their values check the same thing. EBR's own words (epoch,
# announcements) are atomics in ebr-model.c, relaxed unless a FIX_ flag says otherwise; exist.c keeps them
# plain, as written in ebr.c.
#
# expect: ok = no error expected; err = an error expected (a race, an assertion: the existence rows, the
# controls, the witnesses, the calibration outcomes); ? = the question asked.
set -u
cd "${0:A:h}"
models=(${(s:,:)${1:-rc11,tso,arm8}})
only=${2:-.}
genmc=${GENMC:-genmc}
nthreads=${EBR_NTHREADS:-1}
tmo=()
for t in timeout gtimeout; do
  if command -v $t >/dev/null; then tmo=($t ${EBR_TIMEOUT:-12m}); break; fi
done
mkdir -p out

FIX_C11="-DFIX_EPOCH_ACQ -DFIX_ANN_REL -DFIX_ANN_ACQ"
FIX_ALL="$FIX_C11 -DFIX_FENCE"
# the hardware-minimal combination (the one the fix in preparation uses), and a C11-clean one whose fence
# follows every leave's store but not enterQuiescentState's
FIX_PATCH="-DFIX_EPOCH_ACQ -DFIX_ANN_REL -DFIX_FENCE_IF_Q"
FIX_C11CLEAN="$FIX_C11 -DFIX_FENCE_LEAVE"
BIG="-DL0=10 -DL1=4"
# three processors, the third a checker that only enters the runtime: the retirer can only observe the epoch
NP3="-DNP=3 -DCHECKER -DL0=3 -DL1=2 -DLC=9"

# name | expect | file | models it runs under (all, or rc11) | -D flags
configs=(
"exist-epoch|err|exist.c|rc11|-DPAIR_EPOCH"
"exist-ann|err|exist.c|rc11|-DPAIR_ANN"
"exist-qbit|err|exist.c|rc11|-DPAIR_QBIT"
"exist-epoch-cas|ok|exist.c|rc11|-DPAIR_EPOCH_CAS"
"calib-sb-rlx|err|sb-calibration.c|all|"
"calib-sb-scstore|?|sb-calibration.c|all|-DSC_STORE"
"calib-sb-fence|ok|sb-calibration.c|all|-DFENCE"
"calib-sb-fence-cas|?|sb-calibration.c|all|-DFENCE -DT0_CAS"
"calib-mp-plain|?|mp-calibration.c|all|"
"calib-mp-atomic|?|mp-calibration.c|all|-DATOMIC_DATA"
"calib-mp-wrel-dep|?|mp-calibration.c|all|-DATOMIC_DATA -DW_REL"
"calib-mp-wrel-nodep|?|mp-calibration.c|all|-DATOMIC_DATA -DW_REL -DR_NODEP"
"calib-mp-wrel-nodep-racq|ok|mp-calibration.c|all|-DATOMIC_DATA -DW_REL -DR_NODEP -DR_ACQ"
"lit-hm-wit|err|checker-litmus.c|all|$FIX_ALL -DWITNESS"
"lit-hm-current|?|checker-litmus.c|all|"
"lit-hm-annrel|?|checker-litmus.c|all|-DFIX_ANN_REL"
"lit-hm-epochacq|?|checker-litmus.c|all|-DFIX_EPOCH_ACQ"
"lit-patch-hm|?|checker-litmus.c|all|$FIX_PATCH"
"lit-hm-c11|?|checker-litmus.c|all|$FIX_C11"
"lit-hh-wit|err|checker-litmus.c|all|-DQBIT $FIX_ALL -DWITNESS"
"lit-hh-current|?|checker-litmus.c|all|-DQBIT"
"lit-hh-fenceq|?|checker-litmus.c|all|-DQBIT -DFIX_FENCE_IF_Q"
"lit-hh-annrel-epochacq|?|checker-litmus.c|all|-DQBIT -DFIX_ANN_REL -DFIX_EPOCH_ACQ"
"lit-patch-hh|?|checker-litmus.c|all|-DQBIT $FIX_PATCH"
"lit-hh-c11-fenceq|?|checker-litmus.c|all|-DQBIT $FIX_C11 -DFIX_FENCE_IF_Q"
"lit-hh-all|ok|checker-litmus.c|all|-DQBIT $FIX_ALL"
"hm-current|?|ebr-model.c|all|"
"hm-annrel|?|ebr-model.c|all|-DFIX_ANN_REL"
"hm-epochacq|?|ebr-model.c|all|-DFIX_EPOCH_ACQ"
"hm-annrel-epochacq|?|ebr-model.c|all|-DFIX_ANN_REL -DFIX_EPOCH_ACQ"
"hm-c11|?|ebr-model.c|all|$FIX_C11"
"hm-all|ok|ebr-model.c|all|$FIX_ALL"
"hm-all-wit-free|err|ebr-model.c|all|$FIX_ALL -DWITNESS_FREE"
"hm-all-wit-use-free|err|ebr-model.c|all|$FIX_ALL -DWITNESS_USE_THEN_FREE"
"hm-all-wit-late-use-free|err|ebr-model.c|all|$FIX_ALL -DWITNESS_LATE_USE_THEN_FREE"
"hm-all-ctl-skip-check|err|ebr-model.c|all|$FIX_ALL -DSKIP_CHECK"
"hm-all-ctl-two-bags|err|ebr-model.c|all|$FIX_ALL -DTWO_BAGS"
"hm-all-ctl-no-unlink|err|ebr-model.c|all|$FIX_ALL -DNO_UNLINK"
"hh-current|?|ebr-model.c|all|-DQBIT"
"hh-fence|?|ebr-model.c|all|-DQBIT -DFIX_FENCE"
"hh-annsc|?|ebr-model.c|all|-DQBIT -DFIX_ANN_SC"
"hh-annrel-epochacq|?|ebr-model.c|all|-DQBIT -DFIX_ANN_REL -DFIX_EPOCH_ACQ"
"hh-annrel-epochacq-fence|?|ebr-model.c|all|-DQBIT -DFIX_ANN_REL -DFIX_EPOCH_ACQ -DFIX_FENCE"
"hh-c11|?|ebr-model.c|all|-DQBIT $FIX_C11"
"hh-c11-annsc|?|ebr-model.c|all|-DQBIT -DFIX_EPOCH_ACQ -DFIX_ANN_SC -DFIX_ANN_ACQ"
"hh-fenceq|?|ebr-model.c|all|-DQBIT -DFIX_FENCE_IF_Q"
"hh-annrel-epochacq-fenceq|?|ebr-model.c|all|-DQBIT -DFIX_ANN_REL -DFIX_EPOCH_ACQ -DFIX_FENCE_IF_Q"
"hh-c11-fenceq|?|ebr-model.c|all|-DQBIT $FIX_C11 -DFIX_FENCE_IF_Q"
"hh-all|ok|ebr-model.c|all|-DQBIT $FIX_ALL"
"hh-all-wit-use-free|err|ebr-model.c|all|-DQBIT $FIX_ALL -DWITNESS_USE_THEN_FREE"
"hh-all-wit-late-use-free|err|ebr-model.c|all|-DQBIT $FIX_ALL -DWITNESS_LATE_USE_THEN_FREE"
"hh-all-ctl-skip-check|err|ebr-model.c|all|-DQBIT $FIX_ALL -DSKIP_CHECK"
"hm-current-big|?|ebr-model.c|all|$BIG"
"hm-all-big|ok|ebr-model.c|all|$FIX_ALL $BIG"
"hm-all-big-wit-late-use-free|err|ebr-model.c|all|$FIX_ALL $BIG -DWITNESS_LATE_USE_THEN_FREE"
"patch-hm|?|ebr-model.c|all|$FIX_PATCH"
"patch-hm-wit-late-use-free|err|ebr-model.c|all|$FIX_PATCH -DWITNESS_LATE_USE_THEN_FREE"
"patch-hm-ctl-two-bags|err|ebr-model.c|all|$FIX_PATCH -DTWO_BAGS"
"patch-hh|?|ebr-model.c|all|-DQBIT $FIX_PATCH"
"patch-hh-wit-late-use-free|err|ebr-model.c|all|-DQBIT $FIX_PATCH -DWITNESS_LATE_USE_THEN_FREE"
"patch-hh-ctl-skip-check|err|ebr-model.c|all|-DQBIT $FIX_PATCH -DSKIP_CHECK"
"patch-hm-big|?|ebr-model.c|all|$FIX_PATCH $BIG"
"c11clean-hm|ok|ebr-model.c|all|$FIX_C11CLEAN"
"c11clean-hh|ok|ebr-model.c|all|-DQBIT $FIX_C11CLEAN"
"c11clean-hh-wit-late-use-free|err|ebr-model.c|all|-DQBIT $FIX_C11CLEAN -DWITNESS_LATE_USE_THEN_FREE"
"reuse-hm-current|?|ebr-model.c|all|-DREUSE"
"reuse-hm-all|ok|ebr-model.c|all|$FIX_ALL -DREUSE"
"reuse-hm-all-wit-reuse|err|ebr-model.c|all|$FIX_ALL -DREUSE -DWITNESS_REUSE"
"reuse-hh-current|?|ebr-model.c|all|-DQBIT -DREUSE"
"reuse-hh-all|ok|ebr-model.c|all|-DQBIT $FIX_ALL -DREUSE"
"reuse-patch-hm|?|ebr-model.c|all|$FIX_PATCH -DREUSE"
"reuse-patch-hh|?|ebr-model.c|all|-DQBIT $FIX_PATCH -DREUSE"
"retire2-hm-current|?|ebr-model.c|all|-DRETIRE2=1"
"retire2-hm-all|ok|ebr-model.c|all|$FIX_ALL -DRETIRE2=1"
"retire2-hm-all-wit-free2|err|ebr-model.c|all|$FIX_ALL -DRETIRE2=1 -DWITNESS_FREE2"
"retire2-hh-current|?|ebr-model.c|all|-DQBIT -DRETIRE2=1"
"retire2-hh-all|ok|ebr-model.c|all|-DQBIT $FIX_ALL -DRETIRE2=1"
"retire2-patch-hm|?|ebr-model.c|all|$FIX_PATCH -DRETIRE2=1"
"retire2-patch-hh|?|ebr-model.c|all|-DQBIT $FIX_PATCH -DRETIRE2=1"
)
slow=(
"np3-hm-current|?|ebr-model.c|all|$NP3"
"np3-hm-all-wit-late-use-free|err|ebr-model.c|all|$NP3 $FIX_ALL -DWITNESS_LATE_USE_THEN_FREE"
"np3-patch-hm|?|ebr-model.c|all|$NP3 $FIX_PATCH"
"np3-hm-all|ok|ebr-model.c|all|$NP3 $FIX_ALL"
"np3-hh-current|?|ebr-model.c|all|$NP3 -DQBIT"
"np3-patch-hh|?|ebr-model.c|all|$NP3 -DQBIT $FIX_PATCH"
"np3-hh-all|ok|ebr-model.c|all|$NP3 -DQBIT $FIX_ALL"
)
[[ -n ${EBR_SLOW:-} ]] && configs+=("${slow[@]}")

n=0
for cfg in "${configs[@]}"; do
  parts=("${(@s:|:)cfg}")
  name=$parts[1] expect=$parts[2] file=$parts[3] where=$parts[4] flags=$parts[5]
  [[ $name =~ $only ]] || continue
  for m in "${models[@]}"; do
    [[ $where == all || $where == $m ]] || continue
    extra=()
    [[ $m == rc11 || $file != ebr-model.c ]] || extra=(-DATOMIC_FIELDS)
    log=out/$m-$name.out.txt
    {
      print -r -- "# genmc -$m -disable-mm-detector -disable-estimation -nthreads=$nthreads -- ${extra[*]} $flags $file"
      "${tmo[@]}" "$genmc" -$m -disable-mm-detector -disable-estimation -nthreads=$nthreads -- "${extra[@]}" ${=flags} "$file" 2>&1
      print -r -- "# exit $?"
    } >"$log" 2>&1
    rc=$(sed -n 's/^# exit //p' "$log" | tail -1)
    execs=$(sed -n 's/^Number of complete executions explored: \([0-9]*\).*/\1/p' "$log" | tail -1)
    secs=$(sed -n 's/^Total wall-clock time: //p' "$log" | tail -1)
    err=$(grep -m1 -E '^Error: ' "$log" | sed 's/^Error: //')
    if [[ -n $err ]]; then res=ERROR; elif [[ $rc == 124 ]]; then res=TIMEOUT; elif [[ $rc == 0 ]]; then res=no-error; else res="FAILED(rc=$rc)"; fi
    printf '%-5s %-30s expect=%-3s %-8s execs=%-8s %8s %s\n' "$m" "$name" "$expect" "$res" "${execs:-?}" "${secs:-?}" "${err:-}"
    n=$((n + 1))
  done
done
print -r -- "# $n runs"
