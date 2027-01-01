# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields. TEMPORARY folder (branch tmp-u32), not for merging.
KIND=finding
AREA="concurrent collection, debug runtime"
UPSTREAM=""
FORK_PR=""
UPSTREAM_PR=""
BUILDS="up-3305 u32-fix"
PLATFORMS="linux-x86_64 linux-aarch64"
EXPECTED_MACOS="-"
TITLE="PR 316 with a uint32_t field, on upstream main 330541cb9"
CLAIM="main fails; the fix is right in every run, release and debug"
EXPECTED_LINUX="main fails; the fix is right in every run, release and debug"
MINUTES="5-15"

EXPECT "one collection, *: fix" 'right=all'
EXPECT "control, *" 'right=all'
EXPECT --soft "one collection, *: main" 'bad>=1'
