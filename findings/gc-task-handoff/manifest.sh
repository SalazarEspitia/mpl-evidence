# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=guard
TITLE="The GC task handed over without pinning: upstream PR 248 before and after its merge, and main"
AREA="GC, scheduler"
CLAIM="a concurrent collection's GC task that no worker takes is handed to the scheduler thread through a depth-0 ref, which pinned it for good; since PR 248 nothing stays pinned"
UPSTREAM="issue 236 (closed by PR 248)"
FORK_PR="11 (merged)"
UPSTREAM_PR="248 (merged 2026-11-19, f1d78f463)"
BUILDS="up-1943 up-f1d7 main"
PLATFORMS="linux-x86_64 linux-aarch64 darwin-arm64"
EXPECTED_LINUX="before: one GC task pinned per concurrent collection (1,704-1,920 after the last); after and main: 0 pinned"
EXPECTED_MACOS="before: 7,150-14,077 pinned after the last; after and main: 0 pinned"
MINUTES="1-3"
WATCH_ENV="SIDES=main"   # the watch: main only (a guard is watched by default)

# the fix, as merged and on main: the program right, collections run, nothing left pinned (deterministic at procs 1)
EXPECT "gc-task-pins, after" 'right=all'
EXPECT "gc-task-pins, main" 'right=all'
EXPECT "gc-task-pins, after: pinned after the last collection" 'text~collections per run:( [1-9][0-9]*)+; pinned after the last:( 0)+$'
EXPECT "gc-task-pins, main: pinned after the last collection" 'text~collections per run:( [1-9][0-9]*)+; pinned after the last:( 0)+$'
EXPECT "paregex, after, procs 1" 'right=all'
EXPECT "paregex, main, procs 1" 'right=all'
EXPECT "paregex, after, procs 1: pinned after the last collection" 'text~collections per run:( [1-9][0-9]*)+; pinned after the last:( 0)+$'
EXPECT "paregex, main, procs 1: pinned after the last collection" 'text~collections per run:( [1-9][0-9]*)+; pinned after the last:( 0)+$'
# before the merge: the leak (a record of what the guard guards against; soft)
EXPECT --soft "gc-task-pins, before: pinned after the last collection" 'text~pinned after the last:( [1-9][0-9]*)+$'
EXPECT --soft "paregex, before, procs 1: pinned after the last collection" 'text~pinned after the last:( [1-9][0-9]*)+$'
