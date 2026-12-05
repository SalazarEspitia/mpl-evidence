#!/bin/zsh
# Runs check.py's configurations and writes one line per run to out/summary.txt (failing runs: the shortest
# run to the failure in out/NAME.txt).
#   zsh run.sh [quick|full]
# expect: PASS or FAIL; what each row shows is in README.md.
set -u
cd "${0:A:h}"
mode=${1:-quick}
mkdir -p out
: >out/summary.txt
# name | expect | arguments
configs=(
# 1. the bug on main, and PR 273 without PR 272
"main-1w|FAIL|--variant main --writers 1 --k 2 --cap 2 --pre 1"
"main-2w|FAIL|--variant main --writers 2 --k 2 --cap 2 --pre 1"
"main-app|FAIL|--variant main --writers 1 --k 1 --cap 2 --pre 1 --appender 1"
"p273-1w|FAIL|--variant p273 --writers 1 --k 2 --cap 2 --pre 1"
# 2. PR 272 alone: S1, S2, I1, D hold; C1 fails only inside non-fishy chunks (main's hole)
"fix-strict-1w|FAIL|--variant fix --writers 1 --k 2 --cap 2 --pre 1"
"fix-1w-k3|PASS|--variant fix --writers 1 --k 3 --cap 2 --pre 1 --c1 nonfishy --live --cost"
"fix-2w-k2|PASS|--variant fix --writers 2 --k 2 --cap 2 --pre 1 --c1 nonfishy --live"
"fix-2w-k2-cap1|PASS|--variant fix --writers 2 --k 2 --cap 1 --pre 1 --c1 nonfishy --live --cost"
"fix-2w-k2-empty|PASS|--variant fix --writers 2 --k 2 --cap 2 --pre -1 --c1 nonfishy"
"fix-2w-app|PASS|--variant fix --writers 2 --k 1 --cap 2 --pre 1 --appender 1 --c1 nonfishy"
"fix-1w-walks2|PASS|--variant fix --writers 1 --k 3 --cap 2 --pre 1 --walks 2 --c1 nonfishy"
"fix-2w-walks2|PASS|--variant fix --writers 2 --k 2 --cap 2 --pre 1 --walks 2 --c1 nonfishy"
"fix-c0-1w|PASS|--variant fix --writers 1 --k 4 --cap 2 --pre 1 --only-c0"
"fix-c0-2w|FAIL|--variant fix --writers 2 --k 2 --cap 2 --pre 0 --only-c0"
# 3. main, with the NULL dereference taken as the walk's end: the same hole, without PR 272
"main-nos1-1w|PASS|--variant main --writers 1 --k 3 --cap 2 --pre 1 --no-s1 --c1 nonfishy"
"main-nos1-2w|PASS|--variant main --writers 2 --k 2 --cap 2 --pre 1 --no-s1 --c1 nonfishy"
"main-strict-nos1|FAIL|--variant main --writers 1 --k 2 --cap 2 --pre 1 --no-s1"
# 4. PR 272 + PR 273: all of S1, S2, I1, C1, C0, D
"both-1w-k3|PASS|--variant both --writers 1 --k 3 --cap 2 --pre 1 --c0 --live --cost"
"both-2w-k2|PASS|--variant both --writers 2 --k 2 --cap 2 --pre 1 --live"
"both-2w-k2-c0|PASS|--variant both --writers 2 --k 2 --cap 2 --pre 1 --c0"
"both-c0-2w-pre0|PASS|--variant both --writers 2 --k 2 --cap 2 --pre 0 --c0"
"both-2w-k2-cap1|PASS|--variant both --writers 2 --k 2 --cap 1 --pre 1 --live --cost"
"both-2w-k2-empty|PASS|--variant both --writers 2 --k 2 --cap 2 --pre -1"
"both-2w-app|PASS|--variant both --writers 2 --k 1 --cap 2 --pre 1 --appender 1"
"both-1w-walks2|PASS|--variant both --writers 1 --k 3 --cap 2 --pre 1 --walks 2"
"both-2w-walks2|PASS|--variant both --writers 2 --k 2 --cap 2 --pre 1 --walks 2"
# 5. the appender's order: PR 272 with main's order (retireChunk after nextChunk) against PR 273's
"fix-app-strict|FAIL|--variant fix --writers 1 --k 1 --cap 3 --pre 1 --appender 1"
"both-app-cap3|PASS|--variant both --writers 2 --k 1 --cap 3 --pre 1 --appender 1"
)
if [[ $mode == full ]]; then
configs+=(
"fix-3w-k1|PASS|--variant fix --writers 3 --k 1 --cap 1 --pre 1 --c1 nonfishy"
"both-3w-k1|PASS|--variant both --writers 3 --k 1 --cap 1 --pre 1"
"fix-3w-k1-cap2|PASS|--variant fix --writers 3 --k 1 --cap 2 --pre 1 --c1 nonfishy"
"both-3w-k1-cap2|PASS|--variant both --writers 3 --k 1 --cap 2 --pre 1"
"fix-2w-k3|PASS|--variant fix --writers 2 --k 3 --cap 2 --pre 1 --c1 nonfishy"
"both-2w-k3|PASS|--variant both --writers 2 --k 3 --cap 2 --pre 1"
"fix-2w-k2-app|PASS|--variant fix --writers 2 --k 2 --cap 2 --pre 1 --appender 1 --c1 nonfishy"
"both-2w-k2-app|PASS|--variant both --writers 2 --k 2 --cap 2 --pre 1 --appender 1"
)
fi
bad=0
# E: the walk-end states of PR 272 against main's (main with the NULL dereference taken as a stop)
for e in "1w3|--writers 1 --k 3 --cap 2 --pre 1" "2w2|--writers 2 --k 2 --cap 2 --pre 1" "2w2cap1|--writers 2 --k 2 --cap 1 --pre 1" "2w1app|--writers 2 --k 1 --cap 2 --pre 1 --appender 1"; do
  parts=("${(@s:|:)e}")
  python3 check.py --variant main --no-s1 --c1 count ${=parts[2]} --dump-ends out/ends-main-$parts[1].txt >/dev/null
  python3 check.py --variant fix --c1 count ${=parts[2]} --dump-ends out/ends-fix-$parts[1].txt >/dev/null
  nm=$(wc -l <out/ends-main-$parts[1].txt | tr -d ' ') nf=$(wc -l <out/ends-fix-$parts[1].txt | tr -d ' ')
  only=$(comm -13 out/ends-main-$parts[1].txt out/ends-fix-$parts[1].txt | wc -l | tr -d ' ')
  onlym=$(comm -23 out/ends-main-$parts[1].txt out/ends-fix-$parts[1].txt | wc -l | tr -d ' ')
  v=as-expected; [[ $only != 0 ]] && { v=UNEXPECTED; bad=$((bad+1)); }
  printf '%-18s expect=0    %-11s walk-end states: main %s, PR 272 %s, only with PR 272 %s, only on main %s\n' ends-$parts[1] $v $nm $nf $only $onlym >>out/summary.txt
  rm -f out/ends-main-$parts[1].txt out/ends-fix-$parts[1].txt
done
for cfg in "${configs[@]}"; do
  parts=("${(@s:|:)cfg}")
  name=$parts[1] expect=$parts[2] args=$parts[3]
  python3 check.py ${=args} >out/$name.txt 2>&1
  line=$(head -1 out/$name.txt)
  why=""
  [[ $line == FAIL* ]] && why=" :: $(sed -n 2p out/$name.txt | sed 's/^ *//')"
  got=${line%% *}
  v=as-expected
  [[ $got != $expect ]] && { v=UNEXPECTED; bad=$((bad+1)); }
  printf '%-18s expect=%-4s %-11s %s%s\n' $name $expect $v "$line" "$why" >>out/summary.txt
done
cat out/summary.txt
print "unexpected: $bad"
