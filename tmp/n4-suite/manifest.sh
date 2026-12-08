# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields. TEMPORARY folder (branch
# tmp-n4), not for merging.
KIND=finding
TITLE="fix-atomics-version-test bc0f96c37 (runtime/cenv.h: the __atomic helpers for current GCC and clang) on upstream main 10112587c: header choice, MLton's regression suite and MPL's examples against upstream main 10112587c"
AREA="regression"
CLAIM="the runner's gcc gets the older helpers from main's test and the __atomic ones from the fix's; the suite gives the same results as main test by test, and the 13 examples pass, the same run by run"
UPSTREAM=""
FORK_PR="-"
UPSTREAM_PR=""
BUILDS="up-1011 n4"
PLATFORMS="linux-x86_64 linux-aarch64"
EXPECTED_LINUX="header: main=lt48 fix=gte48; suite identical to main's, test by test; examples 13 of 13 in each flavour and processor count, identical to main's run by run"
EXPECTED_MACOS="-"
MINUTES="30-50"

EXPECT "atomics header*" 'text~^main=lt48 fix=gte48'
EXPECT "regression suite, main against the fix" 'text~^identical'
EXPECT "examples, main against the fix*" 'text~^identical'
EXPECT "examples, fix" 'right=all'
EXPECT --soft "examples, main" 'right=all'
