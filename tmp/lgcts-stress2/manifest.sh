# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields. TEMPORARY folder (branch
# tmp-lgcts), not for merging. One of four folders that run the same run.sh, split to fit the 90-minute job limit.
KIND=finding
AREA="regression"
UPSTREAM=""
FORK_PR="83"
UPSTREAM_PR=""
BUILDS="up-5a90 lgcts"
PLATFORMS="linux-x86_64 linux-aarch64"
EXPECTED_MACOS="-"
TITLE="fix-lgc-tospace-entry 09671243c (fork PR 83): a stress test of entangled reads during local collections, part 2 of 2 (600 early and 50 late runs per build), against upstream main 5a90702f0"
CLAIM="main rarely loses a cell an entangled reader holds; the fix doesn't"
EXPECTED_LINUX="the fix right in every run; main wrong or crashed in a few"
MINUTES="40-70"

EXPECT "ccsusd early, fix" 'right=all'
EXPECT "ccsusd late, fix" 'right=all'
EXPECT --soft "ccsusd early, main" 'right=all'
EXPECT --soft "ccsusd late, main" 'right=all'
