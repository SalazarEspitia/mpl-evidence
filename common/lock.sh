# Sourced (bash or zsh) by every script that runs MPL programs, so that only one runs at a time.
# (The owner's repro/lock.sh, unchanged, so that both can share one lock on one machine: lib.sh takes it around
# each program when EV_LOCK names it.)
#
# The lock is a directory (mkdir is atomic). Its holder writes its PID into DIR/pid; a script that
# starts long-lived helpers can add their PIDs with lock_add_pid.
#
# A stopped script often can't remove its lock: a stopped job gets SIGTERM or SIGKILL, and an EXIT trap
# runs on neither. So the next script removes a lock it finds left behind ("stale"):
#   - with a pid file, when none of the PIDs in it is alive any more;
#   - without one (a lock from an older script), when the directory is over 10 minutes old;
# and in both cases only if no MPL program is running (a process whose arguments contain " @mpl "), since
# the stopped script's program may have outlived it. The waiting script's own ancestors don't count, so
# a command line that merely mentions @mpl can't block it.
#
# Waiting is first come, first served. A waiter takes a numbered ticket in DIR.queue/ (the number is
# kept in DIR.queue/.next and handed out under the short-lived mutex DIR.queue/.mutex), and tries for the
# lock only while its ticket is the lowest one there. So a script that releases the lock and takes it
# again for its next program queues behind the scripts already waiting, instead of winning every race.
# Tickets whose waiter has died are removed by the next waiter that looks. A script started before this
# change still takes the lock without a ticket, so until those finish it can still jump the queue.
#
#   lock_take DIR [wait|nowait]  take the lock; "wait" (the default) waits for it, in ticket order;
#                                "nowait" returns 1 if a live holder has it or anyone is waiting
#   lock_traps                   release the lock on INT, TERM and HUP. Also set, at the script's top level
#                                (not in a function: in zsh an EXIT trap set in a function fires when the
#                                function returns):  trap 'lock_release' EXIT
#   lock_release                 release it now (only if this shell holds it)
#   lock_add_pid PID             also count PID as a holder (e.g. a child that must finish first)

LOCK__HELD=

lock__ancestors() {  # this shell and its ancestors, one PID per line
  local p=$$
  while [ -n "$p" ] && [ "$p" -gt 1 ] 2>/dev/null; do
    echo "$p"; p=$(ps -o ppid= -p "$p" 2>/dev/null | tr -d ' ')
  done
}

lock__mpl_running() {  # 0 if some MPL program runs (not counting this shell's ancestors)
  local anc p
  anc=$(lock__ancestors)
  for p in $(pgrep -f ' @mpl ' 2>/dev/null); do
    echo "$anc" | grep -qx "$p" || return 0
  done
  return 1
}

lock__stale() {  # lock__stale DIR: 0 if the lock in DIR was left behind
  local d=$1 p alive=0
  if [ -f "$d/pid" ]; then
    for p in $(cat "$d/pid" 2>/dev/null); do kill -0 "$p" 2>/dev/null && alive=1; done
    [ "$alive" = 0 ] || return 1
  else
    [ -n "$(find "$d" -maxdepth 0 -mmin +10 2>/dev/null)" ] || return 1
  fi
  lock__mpl_running && return 1
  return 0
}

LOCK__TICKET=
LOCK__QDIR=

lock__ticket() {  # lock__ticket QDIR: print a new ticket number (10 digits), handed out in order
  local q=$1 n
  mkdir -p "$q"
  until mkdir "$q/.mutex" 2>/dev/null; do
    # a mutex left by a waiter killed in these few lines: remove it once it's over a minute old
    [ -n "$(find "$q/.mutex" -maxdepth 0 -mmin +1 2>/dev/null)" ] && rmdir "$q/.mutex" 2>/dev/null
    sleep 0.1
  done
  n=$(cat "$q/.next" 2>/dev/null); n=${n:-0}; n=$((10#$n + 1))
  echo "$n" > "$q/.next"
  rmdir "$q/.mutex"
  printf '%010d\n' "$n"
}

lock__head() {  # lock__head QDIR: print the lowest live ticket, removing tickets of dead waiters
  local q=$1 t p
  for t in $(ls "$q" 2>/dev/null | grep -E '^[0-9]{10}$' | sort); do
    p=$(cat "$q/$t" 2>/dev/null)
    if [ -n "$p" ] && kill -0 "$p" 2>/dev/null; then echo "$t"; return 0; fi
    rm -f "$q/$t"
  done
  return 1
}

lock__try() {  # lock__try DIR: take the lock if it's free (removing a stale one first); 0 if taken
  local d=$1
  mkdir "$d" 2>/dev/null && return 0
  if lock__stale "$d"; then
    echo "lock: removing $d, left by $( [ -f "$d/pid" ] && echo "process $(tr '\n' ' ' < "$d/pid")(gone)" || echo "an older script" )" >&2
    rm -f "$d/pid"; rmdir "$d" 2>/dev/null
    mkdir "$d" 2>/dev/null && return 0
  fi
  return 1
}

lock_take() {
  local d=$1 mode=${2:-wait} said=0 q=$1.queue head
  if [ "$mode" != wait ]; then
    lock__head "$q" >/dev/null && return 1   # someone is waiting: don't jump ahead
    lock__try "$d" || return 1
  else
    LOCK__QDIR=$q
    LOCK__TICKET=$(lock__ticket "$q")
    echo $$ > "$q/$LOCK__TICKET"
    while :; do
      head=$(lock__head "$q")
      if [ "$head" = "$LOCK__TICKET" ] && lock__try "$d"; then break; fi
      if [ "$said" = 0 ]; then
        echo "lock: waiting for $d (held by $(cat "$d/pid" 2>/dev/null | tr '\n' ' '); ticket $LOCK__TICKET, first in line $head)" >&2
        said=1
      fi
      sleep 1
    done
    rm -f "$q/$LOCK__TICKET"; LOCK__TICKET=
  fi
  echo $$ > "$d/pid"
  LOCK__HELD=$d
  return 0
}

lock_add_pid() { [ -n "$LOCK__HELD" ] && echo "$1" >> "$LOCK__HELD/pid"; }

lock_release() {
  # a waiter interrupted before it got the lock gives up its ticket
  if [ -n "$LOCK__TICKET" ] && [ -n "$LOCK__QDIR" ]; then rm -f "$LOCK__QDIR/$LOCK__TICKET"; fi
  LOCK__TICKET=
  if [ -n "$LOCK__HELD" ] && [ "$(head -1 "$LOCK__HELD/pid" 2>/dev/null)" = "$$" ]; then
    rm -f "$LOCK__HELD/pid"; rmdir "$LOCK__HELD" 2>/dev/null
  fi
  LOCK__HELD=
}

lock_traps() {
  trap 'lock_release; exit 130' INT
  trap 'lock_release; exit 143' TERM
  trap 'lock_release; exit 129' HUP
}
