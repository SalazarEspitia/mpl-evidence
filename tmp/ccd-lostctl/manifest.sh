# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields. TEMPORARY folder (branch tmp-ccd), not for merging.
KIND=finding
AREA="concurrent collection"
UPSTREAM=""
FORK_PR=""
UPSTREAM_PR=""
BUILDS="up-45d6"
PLATFORMS="linux-x86_64 linux-aarch64"
EXPECTED_MACOS="-"
TITLE="Two overlapping concurrent collections: the program and its control, on upstream main 45d66a4e0"
CLAIM="the program fails in some runs; the control, which keeps the array reachable from the second collection's heap, is right in every run"
EXPECTED_LINUX="the program fails in some runs; the control is right in every run"
MINUTES="5"

EXPECT "lost control, procs 4" 'right=all'
EXPECT --soft "lost, procs 4" 'bad>=1'
