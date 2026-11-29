# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=guard
TITLE="The frontier invariant and a stale bytesNeeded, debug runtime: upstream PR 252 before and after its merge, and main"
AREA="GC, runtime (debug)"
CLAIM="a thread's bytesNeeded kept an older, larger request after a runtime call that guaranteed less, and the debug runtime's frontier invariant failed (issue 213); since PR 252 each call records what it guarantees"
UPSTREAM="issue 213 (closed)"
FORK_PR="6 (merged)"
UPSTREAM_PR="252 (merged 2026-11-20, 64a1816ec)"
BUILDS="up-73c5 up-64a1 main"
PLATFORMS="linux-x86_64 linux-aarch64 darwin-arm64"
EXPECTED_LINUX="before: invariantForMutatorFrontier's assertion (0 of 3 right); after and main: every run right"
EXPECTED_MACOS="before: the assertion in most runs (a race); after and main: every run right"
MINUTES="1"
WATCH_ENV="SIDES=main"   # the watch: main only (a guard is watched by default)

# the fix, as merged and on main: no assertion in RUNS (10) runs; the failure before is a race, so the guard asks
# only that the fixed builds never show it
EXPECT "stale-bytes-needed, debug runtime, after, *" 'right=all'
EXPECT "stale-bytes-needed, debug runtime, main, *" 'right=all'
# before the merge: the assertion (soft: a record of the bug)
EXPECT --soft "stale-bytes-needed, debug runtime, before, *" 'crashed>=1'
