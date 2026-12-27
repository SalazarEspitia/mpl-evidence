# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields. TEMPORARY folder (branch tmp-ccd), not for merging.
KIND=finding
AREA="concurrent collection"
UPSTREAM=""
FORK_PR=""
UPSTREAM_PR=""
BUILDS="up-45d6 ccd-depth ccd-one ccd-p84 ccd-depthdbg ccd-onedbg"
PLATFORMS="linux-x86_64 linux-aarch64"
EXPECTED_MACOS="-"
TITLE="Programs in which a concurrent collection frees reachable objects, on upstream main 45d66a4e0 and two candidate fixes"
CLAIM="main fails; the depth fix cures the one-collection programs, one collection per chain all of them"
EXPECTED_LINUX="main fails; the depth fix cures the one-collection programs, one collection per chain all of them"
MINUTES="15-40"

EXPECT "onecc, procs 4, depth" 'right=all'
EXPECT "onecc, procs 4, one" 'right=all'
EXPECT "lost, procs 4, one" 'right=all'
EXPECT --soft "onecc, procs 4, main" 'right=0'
