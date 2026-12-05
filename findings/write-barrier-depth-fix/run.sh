#!/usr/bin/env bash
# Issue 270's reproducers on upstream main 8fc581924 (build m8fc) and with
# fork PR 50's depth cap (build cap: 8fc581924 + one commit in decheck.c's manage_entangled). The programs are
# write-barrier-depth's (wb217, wb217b, forkleftgc) and three more from the same investigation:
#   nofork    wb217b's phases 1-2, then a churn on E with no fork: main makes no local collection on E after the
#             write (the too-deep heap blocks it) and grows; right = it ends
#   gcbefore  a forced collection on E right after the write: main crashes inside or after it
#   join      an outside reviewer's fixture (sp/, with two compile fixes and a safe point in its wait loop):
#             with max-cc-depth 1, "write" loses the join on main; "nowrite" is the control
# Rows run at procs PROCS (4); forkleftgc also at procs 2 with the cap.
# Usage: ./run.sh    Settings: RUNS (5), DRUNS (3, the debug rows), PROCS (4), MPL_M8FC and MPL_CAP (existing
# compilers), WB_MEM_MB (3000, the memory cap per run), and those of common/lib.sh.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../../common/lib.sh"
RUNS=${RUNS:-5}
DRUNS=${DRUNS:-3}
PROCS=${PROCS:-4}
EV_TLIMIT=${WB_TLIMIT:-30}
EV_MEM_MB=${WB_MEM_MB:-3000}   # lib.sh sets its own default (5000) before this line

ev_init write-barrier-depth-fix "Write barrier: issue 270's reproducers on main 8fc581924 and with the depth cap"
for b in m8fc cap; do
  M=$(ev_mpl "$b") || exit 1
  ev_compile "$M" "wb217.dbg.$b" "$HERE/progs/wb217.mlb" -debug-runtime true || exit 1
  ev_compile "$M" "wb217b.$b" "$HERE/progs/wb217b.mlb" || exit 1
  for v in forkleftgc nofork gcbefore; do ev_compile "$M" "$v.$b" "$HERE/progs/$v.mlb" || exit 1; done
  ev_compile "$M" "join.$b" "$HERE/sp/join.mlb" || exit 1
done
M=$(ev_mpl cap) && ev_compile "$M" forkleftgc.dbg.cap "$HERE/progs/forkleftgc.mlb" -debug-runtime true || exit 1

OKB='wrong sums 0, list still sums right: true'
B=$EV_O/bin
for b in m8fc cap; do
  n=main; [ "$b" = cap ] && n=cap
  for i in $(seq 1 "$DRUNS"); do ev_run "$n: wb217, debug runtime" '^end$' "$B/wb217.dbg.$b" @mpl procs "$PROCS" --; done
  for i in $(seq 1 "$RUNS"); do
    ev_run "$n: wb217b nowrite, release (control)" "$OKB" "$B/wb217b.$b" @mpl procs "$PROCS" -- nowrite
    ev_run "$n: wb217b write, release" "$OKB" "$B/wb217b.$b" @mpl procs "$PROCS" -- write
    ev_run "$n: forkleftgc write, release" '^end$' "$B/forkleftgc.$b" @mpl procs "$PROCS" -- write
    ev_run "$n: join write, release, max-cc-depth 1" '^end$' "$B/join.$b" @mpl procs "$PROCS" max-cc-depth 1 -- write
  done
  for i in $(seq 1 2); do
    ev_run "$n: nofork write, release" '^end$' "$B/nofork.$b" @mpl procs "$PROCS" -- write
    ev_run "$n: gcbefore write, release" '^end$' "$B/gcbefore.$b" @mpl procs "$PROCS" -- write
    ev_run "$n: join nowrite, release, max-cc-depth 1 (control)" '^end$' "$B/join.$b" @mpl procs "$PROCS" max-cc-depth 1 -- nowrite
  done
done
for i in $(seq 1 3); do ev_run "cap: forkleftgc write, release, procs 2" '^end$' "$B/forkleftgc.cap" @mpl procs 2 -- write; done
for i in $(seq 1 2); do ev_run "cap: forkleftgc write, debug runtime" '^end$' "$B/forkleftgc.dbg.cap" @mpl procs "$PROCS" -- write; done

for n in main cap; do
  ev_row "$n: wb217, debug runtime" "main: the assertion depth <= thread->currentDepth; the cap: end (macOS arm64: 2 of 2 / 3 of 3)"
  ev_row "$n: wb217b nowrite, release (control)" "right"
  ev_row "$n: wb217b write, release" "main: crashes or hangs; the cap: right (macOS: 3 of 3 fail / 5 of 5 right)"
  ev_row "$n: forkleftgc write, release" "main: the join is lost (hangs) or crashes; the cap: right (macOS: 3 of 3 hung / 9 of 9 right)"
  ev_row "$n: nofork write, release" "main: grows without a collection on E (macOS: past 3 GB); the cap: right"
  ev_row "$n: gcbefore write, release" "main: crashes (macOS: 2 of 2 SIGSEGV); the cap: right"
  ev_row "$n: join write, release, max-cc-depth 1" "main: crashes or hangs; the cap: right (macOS: 3 of 3 fail / 5 of 5 right)"
  ev_row "$n: join nowrite, release, max-cc-depth 1 (control)" "right"
done
ev_row "cap: forkleftgc write, release, procs 2" "right"
ev_row "cap: forkleftgc write, debug runtime" "right (macOS: 2 of 2)"
missed=$(cat "$EV_O"/runs/*.txt 2>/dev/null | grep -a -c -E 'timeout \(|not stolen|not concurrent' || true)
ev_note "procs $PROCS (forkleftgc also 2). The programs need particular steals; output lines saying the schedule wasn't reached (timeout (...), not stolen, not concurrent): $missed."
ev_note "limit ${EV_TLIMIT} s and ${EV_MEM_MB} MB per run; a hang or the memory cap counts as a failure."
ev_finish
