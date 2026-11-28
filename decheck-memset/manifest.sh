# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=guard
TITLE="The debug runtime's synch-depths table without a memset: upstream PR 245 before and after its merge, and main"
AREA="entanglement, runtime (debug)"
CLAIM="the debug runtime's decheck start-up memset an 8 GB table, so every debug run was that large; since PR 245 the zero-filled mapping is used as it is, and a debug run of a trivial program takes a few MB"
UPSTREAM=""
FORK_PR="1 (merged)"
UPSTREAM_PR="245 (merged 2026-11-19, f541b82d5)"
BUILDS="up-f1d7 up-f541 main"
PLATFORMS="linux-x86_64 linux-aarch64 darwin-arm64"
EXPECTED_LINUX="before: killed over the memory cap (the memset); after and main: right, about 3 MB"
EXPECTED_MACOS="the same as on Linux"
MINUTES="1-2"
WATCH_ENV="SIDES=main"   # the watch: main only (a guard is watched by default)

# the fix, as merged and on main: right under the cap in every run (deterministic)
EXPECT "trivial, debug runtime, after, *" 'right=all'
EXPECT "trivial, debug runtime, main, *" 'right=all'
# before the merge: the memset passes the cap (soft: a record of the bug)
EXPECT --soft "trivial, debug runtime, before, *" 'crashed=all'
