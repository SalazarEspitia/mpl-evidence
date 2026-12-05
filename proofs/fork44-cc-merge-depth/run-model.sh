#!/bin/zsh
# Runs model.py's configurations and writes out/model-summary.txt (full output: out/model-NAME.txt).
#   zsh run-model.sh
# expect: ok = no use-after-free in any reachable state; err = one found.
set -u
cd "${0:A:h}"
mkdir -p out
: >out/model-summary.txt
# name | expect | arguments
configs=(
"main-small|err|main --depth 2 --kids 1 --ccs 1"
"fix-small|ok|fix --depth 2 --kids 1 --ccs 1"
"main|err|main"
"fix|ok|fix --inv --reach out/reach-fix.txt"
"main-continue|ok|main --continue --reach out/reach-main.txt"
"main-inv|ok|main --continue --inv"
"fix-ent|err|fix --ent"
"fix-gap|err|fix --gap"
"main-gap|err|main --gap"
"fix-gap-inv|inv|fix --gap --inv --continue"
"fix-d3k2c3|ok|fix --inv --depth 3 --kids 2 --ccs 3"
"fix-d4k3c2|ok|fix --inv --depth 4 --kids 3 --ccs 2"
"fix-d4k2c3|ok|fix --inv --depth 4 --kids 2 --ccs 3"
)
for cfg in "${configs[@]}"; do
  parts=("${(@s:|:)cfg}")
  name=$parts[1] expect=$parts[2] args=$parts[3]
  log=out/model-$name.txt
  { print -r -- "# python3 model.py $args"; python3 model.py ${=args}; print -r -- "# exit $?"; } >$log 2>&1
  rc=$(sed -n 's/^# exit //p' $log)
  res=FAILED
  [[ $rc == 0 ]] && res=ok
  [[ $rc == 1 ]] && res=err
  [[ $rc == 3 ]] && res=inv
  verdict=UNEXPECTED
  [[ $res == $expect ]] && verdict=as-expected
  printf '%-18s expect=%-3s %-3s %-11s %s\n' $name $expect $res $verdict "$(sed -n 2p $log)" >>out/model-summary.txt
done
# space: every heap configuration the fix reaches, main reaches too (barrier states projected away)
sort -u out/reach-fix.txt >out/reach-fix.sorted; sort -u out/reach-main.txt >out/reach-main.sorted
print -r -- "reach: fix $(wc -l <out/reach-fix.sorted | tr -d ' ') configurations, main $(wc -l <out/reach-main.sorted | tr -d ' '), in fix and not in main: $(comm -23 out/reach-fix.sorted out/reach-main.sorted | wc -l | tr -d ' '), in main and not in fix: $(comm -13 out/reach-fix.sorted out/reach-main.sorted | wc -l | tr -d ' ')" >>out/model-summary.txt
rm -f out/reach-fix.txt out/reach-main.txt out/reach-fix.sorted out/reach-main.sorted
cat out/model-summary.txt
