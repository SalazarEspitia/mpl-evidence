# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields. TEMPORARY folder (branch
# tmp-review3), not for merging.
KIND=finding
TITLE="entanglement through a global ref: does the reader keep the cells? (temporary)"
AREA="entanglement"
CLAIM="diagnostic: global mode loses cells (wrong or crash), local mode right"
UPSTREAM=""
FORK_PR=""
UPSTREAM_PR=""
BUILDS="m1928 m1928f5"
PLATFORMS="linux-x86_64 linux-aarch64"
EXPECTED_LINUX="main: global and local crash (the depth-0 hole, finding 1b); pr5: local right; global (a real depth-0 ref) may still fail"
EXPECTED_MACOS="-"
MINUTES="15-30"

