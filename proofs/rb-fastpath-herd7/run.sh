#!/bin/zsh
# run.sh: runs every litmus test listed in tests.txt (written by gen.py) under its model with herd7, and
# writes out/summary.txt: one line per test, "MODEL NAME Never|Sometimes|Always POS NEG".
#   aarch64        Arm's ARMv8/v9 model as shipped with herdtools7 (aarch64.cat)
#   aarch64-mixed  the same, with -variant mixed (mixed-size accesses, the header byte; adjacent words for ldp)
#   x86            x86-TSO (herd7's x86tso.cat)
#   rc11           RC11 (Lahav et al. 2017, herd7's rc11.cat), for the C11-level version
# herd7 enumerates every candidate execution of the test, so "Never" means no execution allowed by the model has
# the bad outcome. Seconds, little memory. HERD overrides the herd7 on the PATH. The recorded outputs are in
# results/.
set -u
HERE=${0:A:h}; cd $HERE
HERD=${HERD:-herd7}
mkdir -p out
: > out/summary.txt
while read -r model name; do
  case $model in
    aarch64)       args=(-model aarch64.cat) ;;
    aarch64-mixed) args=(-model aarch64.cat -variant mixed) ;;
    x86)           args=(-model x86tso.cat) ;;
    rc11)          args=(-model rc11.cat) ;;
  esac
  $HERD $args $name.litmus > out/$name.txt 2>&1
  obs=$(grep '^Observation' out/$name.txt | awk '{print $3, $4, $5}')
  [ -z "$obs" ] && obs="ERROR $(head -1 out/$name.txt)"
  echo "$model $name $obs" | tee -a out/summary.txt
done < tests.txt
echo "herd7 $($HERD -version)" >> out/summary.txt
