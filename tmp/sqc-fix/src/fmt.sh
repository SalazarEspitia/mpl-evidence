#!/usr/bin/env bash
# fmt.sh ROUNDS CMD...: runs fmtblocks; adds "all rounds right" when it printed ROUNDS lines "...: ok" and its last line, "end"
n=$1; shift; o=$("$@" 2>&1); rc=$?; echo "$o" | tail -40
[ $rc = 0 ] || exit $rc
if [ "$(echo "$o" | grep -a -c ': ok$')" = "$n" ] && echo "$o" | grep -a -q '^end$'; then echo "all rounds right"; fi
