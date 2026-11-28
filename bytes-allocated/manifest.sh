# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=guard
TITLE="gc-summary's bytes allocated, with collection and without: upstream PR 254 before and after its merge, and main"
AREA="GC statistics"
CLAIM="gc-summary's total bytes allocated counted the collector's own chunks (to-space, work lists), so it grew with collection; since PR 254 it counts the program's allocation only, the same with collection on and off"
UPSTREAM="issue 228 (comment)"
FORK_PR="8 (merged)"
UPSTREAM_PR="254 (merged 2026-11-20, 73c55d122)"
BUILDS="up-18ad up-73c5 main"
PLATFORMS="linux-x86_64 linux-aarch64 darwin-arm64"
EXPECTED_LINUX="before: the count with collection is 1.13 times the count without; after and main: 1.00"
EXPECTED_MACOS="the same as on Linux"
MINUTES="1"
WATCH_ENV="SIDES=main"   # the watch: main only (a guard is watched by default)

# the fix, as merged and on main: the program right, and the two counts within 2% (deterministic at procs 1)
EXPECT "alloc-count, collection *, after" 'right=all'
EXPECT "alloc-count, collection *, main" 'right=all'
EXPECT "alloc-count, after: bytes allocated with collection / without" 'text~^ratio (0\.9[89]|1\.0[0-2]) [^;]*(; ratio (0\.9[89]|1\.0[0-2]) [^;]*)*$'
EXPECT "alloc-count, main: bytes allocated with collection / without" 'text~^ratio (0\.9[89]|1\.0[0-2]) [^;]*(; ratio (0\.9[89]|1\.0[0-2]) [^;]*)*$'
# before the merge: the collector's chunks counted (soft: a record of the bug)
EXPECT --soft "alloc-count, before: bytes allocated with collection / without" 'text~^ratio (1\.(0[3-9]|[1-9][0-9])|[2-9]\.)'
