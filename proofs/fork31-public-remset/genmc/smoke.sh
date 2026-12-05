#!/bin/zsh
# smoke.sh MODEL FLAGS...: one GenMC run of remset.c, the last lines of its output
#   zsh genmc/smoke.sh arm8 -DFIX -DNW=2 -DCAP=1 -DQCHK -DOBS -DTAIL30
# Environment: GENMC (default: genmc), TMO_S seconds per run (default 300; uses timeout or gtimeout when one is
# installed, or the command TMO names), TAIL lines of output (default 8).
cd "${0:A:h}"
m=$1; shift
hw=(); [[ $m != rc11 ]] && hw=(-DHW)
tmo=()
for t in ${TMO:-} timeout gtimeout; do
  if command -v $t >/dev/null; then tmo=($t ${TMO_S:-300}); break; fi
done
$tmo ${GENMC:-genmc} --$m -disable-mm-detector --disable-estimation -- "$@" $hw remset.c 2>&1 | grep -vE '^(GenMC v|Copyright|WARNING: In-place)' | tail -${TAIL:-8}
