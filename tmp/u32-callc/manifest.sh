# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields. TEMPORARY folder (branch tmp-u32), not for merging.
KIND=finding
AREA="concurrent collection, debug runtime"
UPSTREAM=""
FORK_PR=""
UPSTREAM_PR=""
BUILDS="up-3305 bt-23 bt-34 bt-35"
PLATFORMS="linux-x86_64 linux-aarch64"
EXPECTED_MACOS="-"
TITLE="Calls from C on upstream main 330541cb9, and with fork PRs 23, 34 and 35"
CLAIM="memory grows with the calls on all four; fork PR 35 alone keeps the number of heaps down in nested calls"
EXPECTED_LINUX="as the claim; not run before"
MINUTES="5-15"
