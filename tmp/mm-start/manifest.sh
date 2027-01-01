# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields. TEMPORARY folder (branch tmp-mm3305), not for merging.
KIND=finding
AREA="fork PRs on today's main"
UPSTREAM=""
FORK_PR=""
UPSTREAM_PR=""
BUILDS="main pir"
PLATFORMS="linux-x86_64 linux-aarch64"
EXPECTED_MACOS="-"
TITLE="Start-up, fork PR 40 with today's main merged in, against main"
CLAIM="every run starts and ends right"
EXPECTED_LINUX="every run starts and ends right"
MINUTES="2-6"

EXPECT "start-up, *: pir*" 'right=all'
