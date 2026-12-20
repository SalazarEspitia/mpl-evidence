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
TITLE="fix-lgc-tospace-entry 09671243c (fork PR 83): MLton's regression suite on the debug runtime, against upstream main 5a90702f0"
CLAIM="the fix changes no regression test result on the debug runtime"
EXPECTED_LINUX="debug suite identical test by test"
MINUTES="30-60"

EXPECT --soft "debug regression suite, main against the fix*" 'text~^identical'
