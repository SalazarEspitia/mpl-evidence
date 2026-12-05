# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields. TEMPORARY folder (branch
# tmp-rbacq), not for merging.
KIND=finding
TITLE="The read barrier fast path's acquire field load: MLton's regression suite and MPL's examples against upstream main ad125186b"
AREA="regression"
CLAIM="the suite gives the same results as main test by test, and the 13 examples pass"
UPSTREAM=""
FORK_PR="-"
UPSTREAM_PR=""
BUILDS="ad12 acq"
PLATFORMS="linux-x86_64 linux-aarch64"
EXPECTED_LINUX="suite identical to main's, test by test; examples 13 of 13 in each flavour and processor count"
EXPECTED_MACOS="-"
MINUTES="30-50"

EXPECT "regression suite, main against acq" 'text~^identical'
EXPECT "examples, main against acq*" 'text~^identical'
EXPECT "examples, acq" 'right=all'
EXPECT --soft "examples, main" 'right=all'
