# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=guard
TITLE="toBignum's assertion and an IntInf's pin and mark bits, debug runtime: upstream PR 259 before and after its merge, and main"
AREA="IntInf, runtime (debug)"
CLAIM="the debug runtime's toBignum asserted an IntInf's whole header, so it failed on a live IntInf with its pin or mark bits set; since PR 259 it compares the type index and valid bit only"
UPSTREAM="issue 257"
FORK_PR="13 (merged)"
UPSTREAM_PR="259 (merged 2026-11-22, ddb5b5c08)"
BUILDS="up-a3c3 up-ddb5 main"
PLATFORMS="linux-x86_64 linux-aarch64 darwin-arm64"
EXPECTED_LINUX="before: pin fails toBignum's assertion at procs 1, markpr at procs 4; after and main: all right"
EXPECTED_MACOS="before: pin fails toBignum's assertion at procs 1 and 4, markpr at procs 4; after and main: all right"
MINUTES="1-2"
WATCH_ENV="SIDES=main"   # the watch: main only (a guard is watched by default)

# the fix, as merged and on main: every run right; markpr's failure before is a race with the marking, so the guard
# asks only that the fixed builds never show the assertion
EXPECT "pin, debug runtime, after, *" 'right=all'
EXPECT "pin, debug runtime, main, *" 'right=all'
# markpr runs its debug builds with heartbeat-us 5000 (run.sh): at the default 500 us its debug runs crawled on GitHub's
# runners (50-120 s or more, on every build) while taking 0.3-0.8 s on a Mac and on a 16-core WSL2 machine; with it,
# 0.4-1.6 s on all three runners (CI runs 46203713721, 46203719890, 46203722039). So every run must be right again.
EXPECT "markpr, debug runtime, after, *" 'right=all'
EXPECT "markpr, debug runtime, main, *" 'right=all'
# before the merge (soft: a record of the bug, on Linux)
EXPECT --soft --on "linux-*" "pin, debug runtime, before, procs 1" 'crashed>=1'
EXPECT --soft --on "linux-*" "markpr, debug runtime, before, procs [34]" 'crashed>=1'
