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
EXPECTED_LINUX="before: pin fails toBignum's assertion at procs 1, markpr at procs 4; after and main: pin right, markpr never asserts (on GitHub's runners its debug runs can hang)"
EXPECTED_MACOS="before: pin fails toBignum's assertion at procs 1 and 4, markpr at procs 4; after and main: all right"
MINUTES="1-2"
WATCH_ENV="SIDES=main"   # the watch: main only (a guard is watched by default)

# the fix, as merged and on main: every run right; markpr's failure before is a race with the marking, so the guard
# asks only that the fixed builds never show the assertion
EXPECT "pin, debug runtime, after, *" 'right=all'
EXPECT "pin, debug runtime, main, *" 'right=all'
# markpr on GitHub's Linux runners: debug runs hang or take minutes on every build, the side before the fix too
# (x86-64 at procs 4, arm64 at procs 1 and 4; CI runs 46187516045, 46193577522, 46193579922), while they take
# 0.3-0.8 s on macOS and on a 16-core WSL2 machine. Not looked into (GAPS). So on Linux the guard asks only that the
# fixed builds never show the bug's own symptom, toBignum's assertion; on macOS, that every run is right.
EXPECT --on "darwin-*" "markpr, debug runtime, after, *" 'right=all'
EXPECT --on "darwin-*" "markpr, debug runtime, main, *" 'right=all'
EXPECT --on "linux-*" "markpr, debug runtime, after, *" 'crashed=0'
EXPECT --on "linux-*" "markpr, debug runtime, main, *" 'crashed=0'
# before the merge (soft: a record of the bug, on Linux)
EXPECT --soft --on "linux-*" "pin, debug runtime, before, procs 1" 'crashed>=1'
EXPECT --soft --on "linux-*" "markpr, debug runtime, before, procs [34]" 'crashed>=1'
