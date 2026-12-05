#!/bin/zsh
# Runs walk.py's configurations (all of them, or those whose name contains $1) and keeps the output in out/.
#   zsh run.sh [NAME-PART]
cd "${0:A:h}"
mkdir -p out
python3 walk.py ${1:-} 2>&1 | tee out/walk${1:+-$1}.txt
