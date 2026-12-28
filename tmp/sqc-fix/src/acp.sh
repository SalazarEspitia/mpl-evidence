#!/usr/bin/env bash
# acp.sh CMD...: runs array-copy-par; adds "same as expected" when its whole output is array-copy-par.expected.txt
o=$("$@" 2>&1); rc=$?; echo "$o"
[ $rc = 0 ] || exit $rc
if [ "$o" = "$(cat "$(dirname "$0")/array-copy-par.expected.txt")" ]; then echo "same as expected"; fi
