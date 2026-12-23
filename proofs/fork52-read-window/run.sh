#!/usr/bin/env bash
# The two handshake models of fork PR 52 (fix-src-acq-window) under GenMC: 15 variants by 4 memory models.
# Usage: ./run.sh    Settings: GENMC (default: genmc on the PATH). Output: results/summary.txt and results/out/.
# GenMC runs with --disable-ipr --disable-sr --disable-load-annotation --disable-assume-propagation: the models
# spin with __VERIFIER_assume on a loaded value, and with GenMC's defaults such a spin can hide a violation.
# Exit status 1 if a row isn't as expected. Bash 3.2 or later; seconds.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
GENMC=${GENMC:-genmc}
command -v "$GENMC" >/dev/null 2>&1 || { echo "no genmc (set GENMC)" >&2; exit 2; }
O=$HERE/results; mkdir -p "$O/out"; : > "$O/summary.txt"
TMO=""; for t in timeout gtimeout; do if command -v $t >/dev/null 2>&1; then TMO="$t 2m"; break; fi; done
# file | name | expect | -D flags     (expect: ok = no error; err = an error; a/b/c/d = rc11/arm8/imm/tso)
CONFIGS='handshake.c|lgc-protocol|ok|-DENTER_REL
handshake.c|lgc-no-reader-fence|err/ok/err/err|-DENTER_REL -DNO_RFENCE
handshake.c|lgc-no-reader-fence-enter-rlx|err|-DNO_RFENCE
handshake.c|lgc-no-collector-fence|err|-DENTER_REL -DNO_CFENCE
handshake.c|lgc-leave-relaxed|err/err/err/ok|-DENTER_REL -DLEAVE_RLX
handshake.c|lgc-cas-window|ok|-DENTER_REL -DCAS
handshake.c|lgc-cas-no-window|err|-DENTER_REL -DCAS_NOWIN
handshake.c|lgc-two-windows|ok|-DENTER_REL -DTWO_WINDOWS
handshake.c|lgc-two-windows-enter-rlx|err/ok/err/ok|-DTWO_WINDOWS
handshake-cc.c|cc-protocol|ok|
handshake-cc.c|cc-no-wait|err|-DNO_WAIT
handshake-cc.c|cc-no-collector-fence|err/ok/err/ok|-DNO_CFENCE
handshake-cc.c|cc-handoff-relaxed|err/err/err/ok|-DHANDOFF_RLX
handshake-cc.c|cc-two-windows|ok|-DTWO_WINDOWS
handshake-cc.c|cc-two-windows-enter-rlx|err/ok/err/ok|-DTWO_WINDOWS -DENTER_RLX'
bad=0; n=0
while IFS='|' read -r file name expect flags; do
  i=0
  for m in rc11 arm8 imm tso; do
    i=$((i + 1)); exp=$expect
    case $expect in */*) exp=$(echo "$expect" | cut -d/ -f$i) ;; esac
    log=$O/out/$m-$name.txt
    # shellcheck disable=SC2086
    { echo "# genmc --disable-ipr --disable-sr --disable-load-annotation --disable-assume-propagation --$m --disable-estimation -- $flags $file"
      (cd "$HERE/genmc" && $TMO "$GENMC" --disable-ipr --disable-sr --disable-load-annotation --disable-assume-propagation --$m --disable-estimation -- $flags "$file") 2>&1
      echo "# exit $?"; } > "$log"
    rc=$(sed -n 's/^# exit //p' "$log" | tail -1)
    execs=$(sed -n 's/^Number of complete executions explored: \([0-9]*\).*/\1/p' "$log" | tail -1)
    blocked=$(sed -n 's/^Number of blocked executions seen: \([0-9]*\).*/\1/p' "$log" | tail -1)
    err=$(grep -m1 -E '^Error: |Assertion violation|race' "$log" | sed 's/^ *//')
    if [ "$rc" = 124 ]; then res=TIMEOUT; elif [ -n "$err" ]; then res=ERROR; elif [ -n "$execs" ]; then res=no-error; else res=FAILED; fi
    if { [ "$exp" = ok ] && [ $res = no-error ]; } || { [ "$exp" = err ] && [ $res = ERROR ]; }; then v=as-expected; else v=UNEXPECTED; bad=$((bad + 1)); fi
    n=$((n + 1))
    printf '%-5s %-30s expect=%-3s %-8s %-11s execs=%s blocked=%s rc=%s %s\n' "$m" "$name" "$exp" "$res" "$v" "${execs:-?}" "${blocked:-0}" "$rc" "${err:-}" >> "$O/summary.txt"
  done
done <<< "$CONFIGS"
echo "$n rows, $((n - bad)) as expected, $bad not" | tee -a "$O/summary.txt"
[ $bad = 0 ]
