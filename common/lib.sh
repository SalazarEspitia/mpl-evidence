# Sourced by each folder's run.sh, and by build.sh, regsuite.sh and examples.sh (bash 3.2 or later; Linux and
# macOS; no paths of any one machine).
#
# Builds
#   ev_mpl NAME [single]           print the path of the compiler for build NAME (common/refs.sh): $MPL_<NAME>
#                                  if set (the name in capitals, "-" as "_": MPL_BASE, MPL_F5_DC5D), else $MPL
#                                  when the folder uses one build ("single"), else common/build.sh builds it
#                                  (cached). A given compiler's tree is checked when its folder records one.
#   ev_plat                        this platform: darwin-arm64, linux-x86_64, linux-aarch64
#
# One program, generic (for scripts that keep their own tables, such as regsuite.sh)
#   ev_exec OUT CMD [ARG...]       run CMD with its output (stdout and stderr) in OUT, under a time limit
#                                  (EV_TLIMIT s) and a memory cap (EV_MEM_MB: the whole process tree is killed
#                                  past it), one program at a time (the lock EV_LOCK). Sets:
#                                    EV_STATUS   exit, signal, hung (killed at the time limit) or memory (killed
#                                                over the cap)
#                                    EV_RC       the exit code (128 + N for signal N); EV_SIG the signal's name
#                                    EV_MS       wall time; EV_PEAK_MB the peak memory (see below), EV_PEAK_SRC
#                                                where it came from: time (exact) or sampled
#                                  EV_CWD (a folder to run in), EV_ENV ("NAME=value ..."), EV_LOCKED=0 (no lock,
#                                  e.g. for a compile) apply to one call when set in front of it.
#   ev_tsv LABEL                   the last ev_exec as one TSV line: label, status, rc, signal, ms, peak MB,
#                                  peak source, output file
#
# A folder's tables (the pack's interface, unchanged)
#   ev_init FOLDER "TITLE"         start: read FOLDER/manifest.sh (below), output folder, platform, tables, traps
#   ev_compile MPL OUT MLB [FLAG...]   compile a program (with segvbt.c, for a backtrace on SIGSEGV/SIGBUS)
#   ev_run ROW OK BIN [ARG...]     ev_exec once and classify the run:
#                                    right    exit 0 and the output matches the regular expression OK
#                                    wrong    exit 0 without it
#                                    crashed  a signal, another exit code, or killed over the memory cap (with
#                                             the signal, and the faulting frames or the failed assertion when
#                                             the output has them)
#                                    hung     still running at the time limit, then killed
#                                  One line per run in OUT/runs.tsv: row, result, ms, detail, peak MB, rc.
#   ev_row ROW "EXPECTED"          add ROW's tally to the table; ev_row_text ROW "RESULT" "EXPECTED" a row the
#                                  folder's script computes itself; ev_note "TEXT" a line under the table
#   ev_median ROW [RESULT], ev_tally ROW
#   ev_finish                      write OUT/results.md and OUT/results.tsv, print the table, and append it to
#                                  $GITHUB_STEP_SUMMARY on CI
#
# Peak memory: with /usr/bin/time (GNU time -v on Linux, -l on macOS) the program's maximum resident set size,
# and on macOS the larger of that and its peak physical footprint (which counts compressed memory). Without it,
# or for a run that was killed, the largest value sampled while it ran (Linux: VmHWM and VmRSS from /proc;
# macOS: the footprint and its lifetime peak, from footprint.c). The memory cap uses the current value, summed
# over the process tree (on macOS the larger of footprint and RSS).
#
# Watching a run without disturbing it: while a program runs, ev_exec looks at it every EV_POLL seconds, for the
# time limit and the memory cap. On a machine with as many CPUs as the program has processors, anything that runs
# beside the program takes CPU time from it, and for an MPL program that can change the result being measured:
# peaks of 9 MB became 100-440 MB in some runs when each look started pgrep, awk and others
# (map/combinations/f5-load/). So:
# - with /usr/bin/time, the first look comes after EV_POLL seconds, not at the start: a run shorter than that has
#   nothing beside it;
# - on Linux a look reads /proc with the shell's own builtins and starts no process (when the kernel gives
#   /proc/PID/task/TID/children; else pgrep and awk, as before);
# - the wait between looks starts no process either, where the shell can do it (bash 4.1 or later).
# On macOS a look still starts ps and the footprint tool.
#
# Settings: EV_OUT (output folder; default FOLDER/out), EV_TLIMIT (s per run, 120), EV_MEM_MB (memory cap per
# run, 5000), EV_POLL (s between looks at a running program, 0.2), EV_KEEP (all: keep every run's output, the default; failed: only
# the runs that weren't right), EV_LOCK (the lock folder that keeps MPL programs one at a time, shared with
# other scripts on the machine: unset, empty or "none" for no lock, as on CI, where a runner runs one job; the
# owner's machines set it to their shared lock, repro/out/.lock), EV_PLATFORM (the platform's label in the
# tables), EV_BUILDS (where build.sh puts compilers; default .builds/ at the top of the repo).

EV_ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
# ev_fdir NAME: a folder's directory. Folders are named by their directory's name: findings/NAME (on main) or
# tmp/NAME (temporary folders, on temporary branches only; CI fails on main if tmp/ holds one). Names are unique
# across the two. Prints findings/NAME when there is none, so a missing folder is reported there.
ev_fdir() {
  if [ -d "$EV_ROOT/tmp/$1" ] && [ -r "$EV_ROOT/tmp/$1/manifest.sh" ]; then echo "$EV_ROOT/tmp/$1"
  else echo "$EV_ROOT/findings/$1"; fi
}
. "$EV_ROOT/common/refs.sh"
. "$EV_ROOT/common/lock.sh"

EV_TLIMIT=${EV_TLIMIT:-120}
EV_MEM_MB=${EV_MEM_MB:-5000}
EV_ENV=${EV_ENV:-}
EV_POLL=${EV_POLL:-0.2}
EV_KEEP=${EV_KEEP:-all}
EV_LOCK=${EV_LOCK:-none}
EV_BUILDS=${EV_BUILDS:-$EV_ROOT/.builds}
case $EV_BUILDS in /*) ;; *) EV_BUILDS=$(pwd)/$EV_BUILDS ;; esac

ev_cores() { getconf _NPROCESSORS_ONLN 2>/dev/null || sysctl -n hw.ncpu; }
ev_now_ms() {
  if [ -n "${EPOCHREALTIME:-}" ]; then local t=${EPOCHREALTIME/[.,]/}; echo $(( t / 1000 ))
  else perl -MTime::HiRes=time -e 'printf "%d\n", time * 1000'; fi
}
ev_say() { echo "$*" >&2; }
ev_plat() { echo "$(uname -s | tr '[:upper:]' '[:lower:]')-$(uname -m)"; }
ev_mlton_os() { uname -s | tr '[:upper:]' '[:lower:]'; }   # MPL's TARGET_OS
ev_mlton_arch() {                                          # MPL's TARGET_ARCH
  case $(uname -m) in x86_64|amd64) echo amd64 ;; aarch64|arm64) echo arm64 ;; *) uname -m ;; esac
}

# ---- memory
EV__FP=""
if [ "$(uname -s)" = Darwin ]; then
  EV__FP=$EV_BUILDS/.tools/footprint-$(ev_plat)
  if [ ! -x "$EV__FP" ] || [ "$EV_ROOT/common/footprint.c" -nt "$EV__FP" ]; then
    mkdir -p "$EV_BUILDS/.tools"
    cc -O2 -o "$EV__FP" "$EV_ROOT/common/footprint.c" 2>/dev/null \
      || { ev_say "lib.sh: couldn't build footprint.c; memory is measured by RSS, which misses compressed memory"; EV__FP=""; }
  fi
fi
# ev_mem PID,PID...: "NOW_KB PEAK_KB", summed over the processes
ev_mem() {
  local pids=$1 rss
  if [ -r /proc/self/status ]; then
    # shellcheck disable=SC2046
    awk '/^VmRSS:/ { r += $2 } /^VmHWM:/ { h += $2 } END { print r + 0, h + 0 }' \
      $(echo "$pids" | tr ',' '\n' | sed 's|.*|/proc/&/status|') 2>/dev/null || echo "0 0"
    return
  fi
  rss=$(ps -o rss= -p "$pids" 2>/dev/null | awk '{ s += $1 } END { print s + 0 }')
  if [ -n "$EV__FP" ]; then
    "$EV__FP" "$pids" 2>/dev/null | awk -v r="$rss" '{ n = ($1 > r ? $1 : r); p = ($2 > n ? $2 : n); print n, p }'
  else echo "$rss $rss"; fi
}
# /usr/bin/time's flag for the full report: -v (GNU, Linux) or -l (macOS); empty when there is none
EV__TIME=""
if [ -x /usr/bin/time ]; then
  if [ "$(uname -s)" = Darwin ]; then EV__TIME=-l
  elif /usr/bin/time -v true >/dev/null 2>&1; then EV__TIME=-v; fi
fi

ev__tree() { local p; for p in $(pgrep -P "$1" 2>/dev/null); do echo "$p"; ev__tree "$p"; done; }
ev__kill_tree() { local p; for p in $(ev__tree "$1"); do kill -9 "$p" 2>/dev/null; done; kill -9 "$1" 2>/dev/null; }

# ev__look PID: one look at a running program. Sets EV__NOW and EV__HWM: the memory in use now and the largest so
# far (KB), summed over PID and its descendants. With EV__PROC=1 (Linux with /proc/PID/task/TID/children) it reads
# /proc with builtins only and starts no process; else it is ev_mem over ev__tree.
EV__PROC=0
[ -r "/proc/$$/task/$$/children" ] && [ -r "/proc/$$/status" ] && EV__PROC=1
ev__proc_tree() {   # appends PID and its descendants to EV__PIDS
  local f kids c
  EV__PIDS="$EV__PIDS $1"
  for f in "/proc/$1"/task/*/children; do
    kids=""; { read -r kids < "$f" || true; } 2>/dev/null   # no newline at its end, so read says 1
    for c in $kids; do ev__proc_tree "$c"; done
  done
}
ev__look() {
  local p k v rss hwm m
  if [ "$EV__PROC" != 1 ]; then
    m=$(ev_mem "$(echo "$1" $(ev__tree "$1") | tr ' ' ',')")
    EV__NOW=${m% *}; EV__HWM=${m#* }
    return
  fi
  EV__PIDS=""; ev__proc_tree "$1"
  EV__NOW=0; EV__HWM=0
  for p in $EV__PIDS; do
    rss=0; hwm=0
    { while read -r k v _; do
        case $k in VmHWM:) hwm=$v ;; VmRSS:) rss=$v; break ;; esac
      done < "/proc/$p/status"; } 2>/dev/null
    EV__NOW=$((EV__NOW + rss)); EV__HWM=$((EV__HWM + hwm))
  done
}
# ev__nap SECONDS: wait. With bash 4.1 or later it is a timed read on a pipe nobody writes to, which starts no
# process; else sleep. The check makes sure the read really waits (a read that returned at once would spin).
EV__NAPFD=""
if [ "${BASH_VERSINFO[0]:-0}" -gt 4 ] || { [ "${BASH_VERSINFO[0]:-0}" = 4 ] && [ "${BASH_VERSINFO[1]:-0}" -ge 1 ]; }; then
  { exec {EV__NAPFD}<> <(:); } 2>/dev/null || EV__NAPFD=""
  if [ -n "$EV__NAPFD" ]; then
    if read -r -t 0.01 -u "$EV__NAPFD" _ 2>/dev/null; then ev__rc=0; else ev__rc=$?; fi
    [ "$ev__rc" -gt 128 ] || { exec {EV__NAPFD}>&-; EV__NAPFD=""; }
    unset ev__rc
  fi
fi
ev__nap() {
  if [ -n "$EV__NAPFD" ]; then read -r -t "$1" -u "$EV__NAPFD" _ 2>/dev/null || true
  else sleep "$1"; fi
}

ev__signame() {  # SIGBUS is 7 on Linux and 10 on macOS
  local bus=7; [ "$(uname -s)" = Darwin ] && bus=10
  case $1 in
    4) echo SIGILL;; 6) echo SIGABRT;; 8) echo SIGFPE;; 9) echo SIGKILL;; 11) echo SIGSEGV;; 15) echo SIGTERM;;
    "$bus") echo SIGBUS;; *) echo "signal $1";;
  esac
}

# ---- one program
EV__PID=""
ev_traps() {   # stopped: kill the running program's tree and give the lock back
  trap 'ev__stop 130' INT; trap 'ev__stop 143' TERM; trap 'ev__stop 129' HUP
  trap 'lock_release' EXIT
}
ev__stop() { [ -n "$EV__PID" ] && ev__kill_tree "$EV__PID"; lock_release; exit "$1"; }

ev_exec() {
  local out=$1; shift
  local tf rcf pid s0 status="" now=0 peak=0 n p rc ms tpk locked=0
  case $out in /*) ;; *) out=$(pwd)/$out ;; esac
  tf=$out.time; rcf=$out.rc
  rm -f "$tf" "$tf.err" "$rcf"
  if [ "${EV_LOCKED:-1}" != 0 ] && [ "$EV_LOCK" != none ]; then
    mkdir -p "$(dirname "$EV_LOCK")"; lock_take "$EV_LOCK" wait; locked=1
  fi
  # shellcheck disable=SC2086
  (
    [ -n "$EV__NAPFD" ] && exec {EV__NAPFD}>&-   # the program doesn't inherit ev__nap's pipe
    if [ -n "${EV_CWD:-}" ]; then cd "$EV_CWD" || { echo "127 0" > "$rcf"; exit 1; }; fi
    t0=$(ev_now_ms)
    if [ -n "$EV__TIME" ]; then
      env $EV_ENV /usr/bin/time "$EV__TIME" -o "$tf" sh -c 'o=$1; shift; exec "$@" > "$o" 2>&1' sh "$out" "$@" < /dev/null 2> "$tf.err"
    else
      env $EV_ENV "$@" > "$out" 2>&1 < /dev/null
    fi
    rc=$?; t1=$(ev_now_ms)
    echo "$rc $((t1 - t0))" > "$rcf"
  ) 2>/dev/null &
  pid=$!; EV__PID=$pid; s0=$SECONDS
  [ "$locked" = 1 ] && lock_add_pid "$pid"
  # With /usr/bin/time the peak doesn't depend on these looks, so the first one waits: see "Watching a run" above.
  [ -n "$EV__TIME" ] && ev__nap "$EV_POLL"
  while kill -0 "$pid" 2>/dev/null; do
    ev__look "$pid"; n=$EV__NOW; p=$EV__HWM
    [ "${n:-0}" -gt "$now" ] 2>/dev/null && now=$n
    [ "${p:-0}" -gt "$peak" ] 2>/dev/null && peak=$p
    if [ $((SECONDS - s0)) -ge "$EV_TLIMIT" ]; then status=hung
    elif [ "${n:-0}" -gt $((EV_MEM_MB * 1024)) ] 2>/dev/null; then status=memory; fi
    if [ -n "$status" ]; then
      # TEMPORARY (tmp-pr79hang): a folder may define ev_on_hang PID OUT, run before a hung run is killed
      [ "$status" = hung ] && declare -F ev_on_hang >/dev/null && ev_on_hang "$pid" "$out"
      ev__kill_tree "$pid"; break
    fi
    ev__nap "$EV_POLL"
  done
  wait "$pid" 2>/dev/null
  EV__PID=""
  [ "$locked" = 1 ] && lock_release
  { read -r rc ms < "$rcf"; } 2>/dev/null || { rc=137; ms=$(( (SECONDS - s0) * 1000 )); }
  rm -f "$rcf"
  [ "$now" -gt "$peak" ] && peak=$now
  EV_PEAK_SRC=sampled
  tpk=""
  if [ -z "$status" ] && [ -s "$tf" ]; then
    if [ "$EV__TIME" = -v ]; then tpk=$(awk -F': ' '/Maximum resident set size/ { print $2 }' "$tf")
    else tpk=$(awk '/maximum resident set size|peak memory footprint/ { v = int($1 / 1024); if (v > m) m = v } END { if (m) print m }' "$tf"); fi
    if [ -n "$tpk" ]; then peak=$tpk; EV_PEAK_SRC=time; fi
  fi
  EV_PEAK_MB=$(( (peak + 1023) / 1024 ))
  EV_RC=$rc; EV_MS=$ms; EV_SIG=""
  if [ -n "$status" ]; then EV_STATUS=$status
  elif [ "$rc" -gt 128 ] && [ "$rc" -lt 160 ]; then EV_STATUS=signal; EV_SIG=$(ev__signame $((rc - 128)))
  else EV_STATUS=exit; fi
  if [ "$EV_STATUS" = exit ] && [ -s "$tf" ] && grep -q 'terminated by signal' "$tf"; then
    EV_STATUS=signal; EV_SIG=$(ev__signame "$(sed -n 's/.*terminated by signal \([0-9]*\).*/\1/p' "$tf" | head -1)")
  fi
  rm -f "$tf" "$tf.err"
  return 0
}
ev_tsv() { printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$1" "$EV_STATUS" "$EV_RC" "${EV_SIG:--}" "$EV_MS" "$EV_PEAK_MB" "$EV_PEAK_SRC" "${2:-}"; }

# ---- builds
# ev_mpl_tree MPL: the tree a compiler was built from, when its folder records it (build.sh's .tree), or when
# it sits in a clean git worktree as NAME/build/bin/mpl (the owner's repro/build-variant.sh); else nothing
ev_mpl_tree() {
  local b w top
  b=$(cd "$(dirname "$1")/.." 2>/dev/null && pwd -P) || return 0
  if [ -r "$b/.tree" ]; then cat "$b/.tree"; return 0; fi
  w=$(dirname "$b")
  top=$(git -C "$w" rev-parse --show-toplevel 2>/dev/null) || return 0
  [ "$(cd "$top" && pwd -P)" = "$w" ] || return 0
  [ -z "$(GIT_OPTIONAL_LOCKS=0 git -C "$w" status --porcelain --untracked-files=no 2>/dev/null)" ] || return 0
  git -C "$w" rev-parse 'HEAD^{tree}' 2>/dev/null
}

ev_mpl() {
  local name=$1 single=${2:-} var val tree want out recipe label note
  var=MPL_$(echo "$name" | tr 'abcdefghijklmnopqrstuvwxyz-' 'ABCDEFGHIJKLMNOPQRSTUVWXYZ_')
  eval "val=\${$var:-}"
  if [ -z "$val" ] && [ "$single" = single ]; then val=${MPL:-}; var=MPL; fi
  want=$(ref_tree "$name"); recipe=$(ref_recipe "$name"); label=$(ref_label "$name")
  if [ -n "$val" ]; then
    [ -x "$val" ] || { ev_say "ev_mpl: $var=$val is not an executable"; return 1; }
    tree=$(ev_mpl_tree "$val")
    if [ -z "$tree" ] || [ -z "$want" ] || [ "$want" = - ]; then note="its tree not checked"
    elif [ "$tree" = "$want" ]; then note="tree ${tree:0:9}, as recorded"
    else note="tree ${tree:0:9}, NOT the recorded ${want:0:9}"; ev_say "ev_mpl: $var=$val was built from tree $tree, not ${want} ($name)"; fi
    [ -n "${EV_O:-}" ] && echo "\`$name\`: \`$label\` ($recipe), compiler given by the caller ($var; $note)" >> "$EV_O/builds.txt"
    echo "$val"; return 0
  fi
  [ -n "$recipe" ] || { ev_say "ev_mpl: no build named $name in common/refs.sh"; return 1; }
  # a build made by the pack's build.sh, as the pack's workflow restores it: .builds/COMMIT
  if [ -n "$(ref_commit "$name")" ] && [ -x "$EV_BUILDS/$(ref_commit "$name")/bin/mpl" ] \
     && [ "$(cat "$EV_BUILDS/$(ref_commit "$name")/.commit" 2>/dev/null)" = "$(ref_commit "$name")" ]; then
    out=$EV_BUILDS/$(ref_commit "$name")
  else
    out=$("$EV_ROOT/common/build.sh" "$name") || return 1
  fi
  [ -n "${EV_O:-}" ] && echo "\`$name\`: \`$label\` ($recipe), tree ${want:0:9}, built by common/build.sh ($(cut -d' ' -f1 "$out/.complete" 2>/dev/null || echo "the pack's build"))" >> "$EV_O/builds.txt"
  echo "$out/bin/mpl"
}

# ---- a folder's manifest and expectations
# A folder's manifest.sh (sourced by ev_init, and read by the driver ./ev) sets:
#   KIND=guard|finding   a guard's job fails when a hard expectation doesn't hold; a finding's never fails on
#                        its results (crashes are its evidence) and only says whether they match
#   TITLE, AREA, CLAIM   for the index (./ev index), with UPSTREAM ("issue 260, issue 261"), FORK_PR ("36"),
#                        UPSTREAM_PR, EXPECTED_LINUX and EXPECTED_MACOS (one phrase each), MINUTES ("3-8")
#   BUILDS               the names of common/refs.sh it uses; PLATFORMS (ev_plat names) it runs on in CI
#   GROUP                a finding's section in findings/README.md's index (./ev index): reads-pins, suspects,
#                        ebr, lists, depth0 or standalone (the review groups); a guard is listed with the guards
#   SMOKE=yes            in the smoke set: what CI runs when only common/ or ev changed (./ev plan --changed)
#   WATCH=yes            its runs on the build "main" are its main side: ./ev watch runs it each week with
#                        upstream main's head in place of main, with the settings WATCH_ENV ("NAME=value ...")
#                        that leave out its other builds. A guard is watched unless it says WATCH=no
# and lists its expectations, each checked against the rows of its table:
#   EXPECT [--soft] [--on PLATFORM_GLOB] "ROW_GLOB" COND [COND...]
#     COND is KEY OP VALUE: KEY right, wrong, crashed, hung, bad (not right) or runs, with OP =, >= or <= and a
#     number or "all" (every run of the row); or text~REGEX (the row's result text, for ev_row_text rows).
#     --soft: reported, but never fails a guard. --on: only on matching platforms (e.g. "linux-*").
KIND=finding
EV_EXPECTS=""
EV_US=$(printf '\037')
EXPECT() {
  local strength=hard on='*' row c conds=""
  while [ $# -gt 0 ]; do
    case $1 in --soft) strength=soft; shift ;; --on) on=$2; shift 2 ;; *) break ;; esac
  done
  row=${1:?EXPECT: no row}; shift
  [ $# -gt 0 ] || { ev_say "EXPECT $row: no condition"; return 2; }
  for c in "$@"; do conds="$conds${conds:+$EV_US}$c"; done
  EV_EXPECTS="$EV_EXPECTS$strength$EV_TAB$on$EV_TAB$row$EV_TAB$conds
"
}

# ev__cond ROW COND: 0 if COND holds for ROW, 1 if not, 2 if it can't be told (the row didn't run)
ev__cond() {
  local row=$1 c=$2 key op val n v re='^(right|wrong|crashed|hung|bad|runs)(>=|<=|=)([0-9]+|all)$' text
  case $c in
    text~*)
      text=$(awk -F'\t' -v r="$row" '$2 == r { print $4 }' "$EV_O/rows.tsv" | tail -1)
      [ -n "$text" ] || return 2
      echo "$text" | grep -q -E -- "${c#text~}"; return $? ;;
  esac
  [[ $c =~ $re ]] || { ev_say "EXPECT: can't read the condition \"$c\""; return 1; }
  key=${BASH_REMATCH[1]}; op=${BASH_REMATCH[2]}; val=${BASH_REMATCH[3]}
  n=$(awk -F'\t' -v r="$row" '$1 == r' "$EV_O/runs.tsv" | grep -c . || true)
  [ "$n" -gt 0 ] || return 2
  case $key in
    runs) v=$n ;;
    bad) v=$(( n - $(awk -F'\t' -v r="$row" '$1 == r && $2 == "right"' "$EV_O/runs.tsv" | grep -c . || true) )) ;;
    *) v=$(awk -F'\t' -v r="$row" -v k="$key" '$1 == r && $2 == k' "$EV_O/runs.tsv" | grep -c . || true) ;;
  esac
  [ "$val" = all ] && val=$n
  case $op in "=") [ "$v" -eq "$val" ] ;; ">=") [ "$v" -ge "$val" ] ;; "<=") [ "$v" -le "$val" ] ;; esac
}

# ev__match ROW: prints "yes", "no: COND, ..." (with "(soft)" when only soft ones fail), "not run" or "-"
ev__match() {
  local row=$1 strength on glob conds c fail="" softfail="" any=0 r IFS_
  while IFS="$EV_TAB" read -r strength on glob conds; do
    [ -n "$strength" ] || continue
    # shellcheck disable=SC2254
    case $EV_PLATFORM in $on) ;; *) continue ;; esac
    # shellcheck disable=SC2254
    case $row in $glob) ;; *) continue ;; esac
    any=1
    IFS_=$IFS; IFS=$EV_US
    for c in $conds; do
      IFS=$IFS_
      ev__cond "$row" "$c"; r=$?
      if [ "$r" = 2 ]; then echo "not run"; return; fi
      if [ "$r" != 0 ]; then
        if [ "$strength" = soft ]; then softfail="$softfail${softfail:+, }$c"; else fail="$fail${fail:+, }$c"; fi
      fi
      IFS=$EV_US
    done
    IFS=$IFS_
  done <<EOF
$EV_EXPECTS
EOF
  if [ "$any" = 0 ]; then echo "-"
  elif [ -n "$fail" ]; then echo "no: $fail${softfail:+; soft: $softfail}"
  elif [ -n "$softfail" ]; then echo "no (soft): $softfail"
  else echo yes; fi
}

# ---- a folder's tables
ev_init() {
  EV_FINDING=$1; EV_TITLE=$2
  EV_PLATFORM=${EV_PLATFORM:-$(ev_plat)}
  if [ -r "$(ev_fdir "$EV_FINDING")/manifest.sh" ]; then . "$(ev_fdir "$EV_FINDING")/manifest.sh"; fi
  EV_O=${EV_OUT:-$(ev_fdir "$EV_FINDING")/out}
  rm -rf "$EV_O"; mkdir -p "$EV_O/bin" "$EV_O/runs"
  EV_O=$(cd "$EV_O" && pwd)
  : > "$EV_O/runs.tsv"; : > "$EV_O/rows.tsv"; : > "$EV_O/notes.txt"; : > "$EV_O/builds.txt"
  EV_T0=$(date +%s)
  ev_traps
  ev_say "== $EV_FINDING ($KIND) on $EV_PLATFORM ($(ev_cores) cores); output in $EV_O"
}

# ev_compile MPL OUT MLB [FLAG...]: MLB is a path; the binary is EV_O/bin/OUT
ev_compile() {
  local mpl=$1 out=$2 mlb=$3; shift 3
  ( cd "$(dirname "$mlb")" && "$mpl" "$@" -output "$EV_O/bin/$out" "$(basename "$mlb")" "$EV_ROOT/common/segvbt.c" ) \
    > "$EV_O/bin/$out.compile.log" 2>&1 \
    || { ev_say "compile failed: $out; the end of $EV_O/bin/$out.compile.log:"; tail -20 "$EV_O/bin/$out.compile.log" >&2; return 1; }
}

# The frames of the faulting thread, innermost first, from segvbt.c's output (glibc and macOS formats).
ev__frames() {
  local out=$1 bin=$2
  awk '/^segv-bt: /{f=1; next} f' "$out" | head -14 | while IFS= read -r l; do
    local name="" off="" mod in
    case $l in
      *"("*")"*"["*)
        mod=${l%%(*}; in=${l#*(}; in=${in%%)*}
        name=${in%%+*}; off=${in#*+}; [ "$off" = "$in" ] && off=""
        if [ -z "$name" ] && [ "$mod" = "$bin" ] && command -v addr2line >/dev/null; then
          name=$(addr2line -f -e "$bin" "$off" 2>/dev/null | head -1)
        fi
        { [ -z "$name" ] || [ "$name" = "??" ]; } && name="$(basename "$mod")+$off" ;;
      *) name=$(echo "$l" | awk '{ print $4 }') ;;
    esac
    echo "$name"
  done | awk 'BEGIN { skip = 1 }
      skip && ($0 ~ /segvbtHandler|_sigtramp|__restore_rt|__kernel_rt_sigreturn|^libc\.so\.6\+|^linux-vdso|^libsystem_platform/) { next }
      { skip = 0; print }' | head -4 | tr '\n' ' ' | sed 's/ $//; s/ / < /g'
}

ev_run() {
  local row=$1 ok=$2 bin=$3; shift 3
  local n out fa fr as sig
  n=$(awk -F'\t' -v r="$row" '$1 == r' "$EV_O/runs.tsv" | grep -c . || true); n=$((n + 1))
  out=$EV_O/runs/$(echo "$row" | tr -c 'A-Za-z0-9._\n-' '_').$n.txt
  ev_exec "$out" "$bin" "$@"
  EV_DETAIL=""
  if [ "$EV_STATUS" = hung ]; then EV_RES=hung; EV_DETAIL="killed at ${EV_TLIMIT} s"
  elif [ "$EV_STATUS" = memory ]; then EV_RES=crashed; EV_DETAIL="killed over ${EV_MEM_MB} MB"
  elif [ "$EV_STATUS" = exit ] && [ "$EV_RC" = 0 ] && grep -a -q -E "$ok" "$out"; then EV_RES=right
  elif [ "$EV_STATUS" = exit ] && [ "$EV_RC" = 0 ]; then EV_RES=wrong; EV_DETAIL=$(tail -1 "$out" | cut -c1-100)
  else
    EV_RES=crashed
    if [ "$EV_STATUS" = signal ]; then sig=$EV_SIG; else sig="exit $EV_RC"; fi
    as=$(grep -a -m1 'Assertion' "$out" | sed -E 's/^.*Assertion/Assertion/; s/, function .*//; s/[`'"'"']//g' | cut -c1-90)
    fa=$(grep -a -m1 '^segv-bt: ' "$out" | sed -E 's/.* at //')
    fr=$(ev__frames "$out" "$bin")
    if [ -n "$as" ]; then EV_DETAIL="$sig: $as"
    elif [ -n "$fr" ]; then EV_DETAIL="$sig in $fr"
    else EV_DETAIL="$sig"; fi
    [ -n "$fa" ] && echo "$row run $n: $sig, fault address $fa, frames: ${fr:-none}" >> "$EV_O/crashes.txt"
  fi
  printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$row" "$EV_RES" "$EV_MS" "$EV_DETAIL" "$EV_PEAK_MB" "$EV_RC" >> "$EV_O/runs.tsv"
  [ "$EV_KEEP" = failed ] && [ "$EV_RES" = right ] && rm -f "$out"
  ev_say "  $row run $n: $EV_RES${EV_DETAIL:+ ($EV_DETAIL)}, $EV_MS ms, $EV_PEAK_MB MB"
}

# ev_median ROW [RESULT]: median wall time (ms) of ROW's runs (those with RESULT, default right), or "-"
ev_median() {
  awk -F'\t' -v r="$1" -v w="${2:-right}" '$1 == r && $2 == w { print $3 }' "$EV_O/runs.tsv" | sort -n \
    | awk '{ a[NR] = $1 } END { if (NR == 0) print "-"; else if (NR % 2) print a[(NR + 1) / 2]; else print int((a[NR / 2] + a[NR / 2 + 1]) / 2) }'
}

# ev_tally ROW: "R right of N; C crashed (kind xK, ...); W wrong; H hung" (zero counts left out)
ev_tally() {
  awk -F'\t' -v r="$1" '
    $1 == r { n++; c[$2]++; if ($2 == "crashed") { k = $4; sub(/ < .*/, "", k); if (!(k in d)) order[++nk] = k; d[k]++ } }
    END {
      if (n == 0) { print "not run"; exit }
      s = (c["right"] + 0) " right of " n
      if (c["crashed"]) { s = s "; " c["crashed"] " crashed ("; for (i = 1; i <= nk; i++) s = s (i > 1 ? ", " : "") order[i] (d[order[i]] > 1 ? " x" d[order[i]] : ""); s = s ")" }
      if (c["wrong"]) s = s "; " c["wrong"] " wrong"
      if (c["hung"]) s = s "; " c["hung"] " hung"
      print s
    }' "$EV_O/runs.tsv"
}

ev_row() {
  local row=$1 expected=${2:-} med
  med=$(ev_median "$row"); [ "$med" = "-" ] || med=$(awk -v m="$med" 'BEGIN { printf "%.2f s", m / 1000 }')
  printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$EV_FINDING" "$row" "$EV_PLATFORM" "$(ev_tally "$row")" "$med" "$expected" >> "$EV_O/rows.tsv"
}
# ev_row_text ROW "RESULT" "EXPECTED": a row whose result the folder's script computes itself
ev_row_text() { printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$EV_FINDING" "$1" "$EV_PLATFORM" "$2" "-" "${3:-}" >> "$EV_O/rows.tsv"; }
ev_note() { echo "$*" >> "$EV_O/notes.txt"; }

ev_finish() {
  local md=$EV_O/results.md row m nrows=0 nyes=0 nno=0 nhard=0 rc=0
  # each row's match with the manifest's expectations, as a seventh column of rows.tsv
  : > "$EV_O/rows.m.tsv"
  while IFS= read -r line; do
    row=$(printf '%s' "$line" | cut -f2)
    m=$(ev__match "$row")
    printf '%s\t%s\n' "$line" "$m" >> "$EV_O/rows.m.tsv"
    [ "$m" = "-" ] && continue
    nrows=$((nrows + 1))
    case $m in yes) nyes=$((nyes + 1)) ;; "no:"*) nno=$((nno + 1)); nhard=$((nhard + 1)) ;; *) nno=$((nno + 1)) ;; esac
  done < "$EV_O/rows.tsv"
  mv "$EV_O/rows.m.tsv" "$EV_O/rows.tsv"
  if [ "$KIND" = guard ] && [ "$nhard" -gt 0 ]; then rc=1; fi
  {
    echo "### $EV_TITLE"
    echo
    echo "Platform: \`$EV_PLATFORM\` ($(uname -srm), $(ev_cores) cores), $(date -u '+%Y-%m-%d %H:%M UTC'), $(( $(date +%s) - EV_T0 )) s."
    echo
    echo "| Run | Result | Median time of the right runs | Expected | Matches expected |"
    echo "|---|---|---|---|---|"
    awk -F'\t' '{ printf "| %s | %s | %s | %s | %s |\n", $2, $4, $5, $6, $7 }' "$EV_O/rows.tsv"
    echo
    if [ "$nrows" -gt 0 ]; then
      echo "Expectations (manifest.sh, $KIND): $nyes of $nrows rows match$( [ "$nno" -gt 0 ] && echo "; $nno don't ($nhard on a hard expectation)")$( [ "$rc" != 0 ] && echo ': **the guard fails**')."
      echo
    fi
    if [ -s "$EV_O/notes.txt" ]; then sed 's/^/- /' "$EV_O/notes.txt"; echo; fi
    echo "Builds:"
    sort -u "$EV_O/builds.txt" | sed 's/^/- /'
    echo
    echo "Peak memory per run (MB, $( [ -n "$EV__TIME" ] && echo "from /usr/bin/time $EV__TIME" || echo sampled)): $(awk -F'\t' '$5 != "" { if ($5 + 0 > m) m = $5 + 0 } END { print "largest " m + 0 }' "$EV_O/runs.tsv"); each run's in runs.tsv."
    if [ -s "$EV_O/crashes.txt" ]; then
      echo
      echo "<details><summary>Crashes with a backtrace ($(grep -c . "$EV_O/crashes.txt"))</summary>"
      echo
      echo '```'
      head -60 "$EV_O/crashes.txt"
      echo '```'
      echo "</details>"
    fi
    echo
  } > "$md"
  cp "$EV_O/rows.tsv" "$EV_O/results.tsv"
  { echo "folder: $EV_FINDING"; echo "kind: $KIND"; echo "platform: $EV_PLATFORM"; echo "rows with expectations: $nrows"
    echo "match: $nyes"; echo "do not match: $nno"; echo "hard mismatches: $nhard"; echo "status: $( [ "$rc" = 0 ] && echo pass || echo fail)"; } > "$EV_O/verdict.txt"
  cat "$md"
  if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then cat "$md" >> "$GITHUB_STEP_SUMMARY"; fi
  rm -rf "$EV_O/bin"
  ev_say "== done: $md ($( [ "$rc" = 0 ] && echo pass || echo 'FAIL: a guard expectation does not hold'))"
  return "$rc"
}
