# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields. TEMPORARY folder (branch
# tmp-lgcts), not for merging. One of six folders that run the same run.sh, split to fit the 90-minute job limit.
KIND=finding
AREA="regression"
UPSTREAM=""
FORK_PR="83"
UPSTREAM_PR=""
BUILDS="c3 c3lgcts"
PLATFORMS="linux-x86_64 linux-aarch64"
EXPECTED_MACOS="-"
TITLE="combo3 (main + fork PRs 30, 31, 45, 52, 55, 56, 46) against combo3 + fix-lgc-tospace-entry 09671243c (fork PR 83): a stress test of entangled reads during local collections, part 2 of 2 (600 early and 50 late runs per build)"
CLAIM="with the open fixes of the same crash family under both builds, the fix is right and crash-free in every run"
EXPECTED_LINUX="combo3 + the fix right in every run; combo3 wrong in a few"
MINUTES="40-70"

EXPECT "ccsusd early, fix" 'right=all'
EXPECT "ccsusd late, fix" 'right=all'
EXPECT --soft "ccsusd early, main" 'right=all'
EXPECT --soft "ccsusd late, main" 'right=all'
