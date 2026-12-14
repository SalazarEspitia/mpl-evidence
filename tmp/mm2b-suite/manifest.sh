# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields. TEMPORARY folder (branch
# tmp-mm2), not for merging.
KIND=finding
TITLE="fix-levelhead-depth-atomics a0504130c (fork PR 71's head: relaxed atomic accesses to chunk->levelHead (union-find) and to heap records' depth; path compression by compare-and-swap) on upstream main 10112587c: MLton's regression suite and MPL's examples against upstream main 10112587c"
AREA="regression"
CLAIM="the suite gives the same results as main test by test, and the 13 examples pass, the same run by run"
UPSTREAM=""
FORK_PR="-"
UPSTREAM_PR=""
BUILDS="up-1011 mm2b"
PLATFORMS="linux-x86_64 linux-aarch64"
EXPECTED_LINUX="suite identical to main's, test by test; examples 13 of 13 in each flavour and processor count, identical to main's run by run"
EXPECTED_MACOS="-"
MINUTES="30-50"

EXPECT "regression suite, main against the fix" 'text~^identical'
EXPECT "examples, main against the fix*" 'text~^identical'
EXPECT "examples, fix" 'right=all'
EXPECT --soft "examples, main" 'right=all'
