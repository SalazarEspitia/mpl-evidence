# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields. TEMPORARY folder (branch
# tmp-ccsus), not for merging. One of three folders that split ccsus-suite to fit the x86-64 job limit (run.sh).
KIND=finding
AREA="regression"
UPSTREAM=""
FORK_PR="82"
UPSTREAM_PR=""
BUILDS="up-5a90 ccs"
PLATFORMS="linux-x86_64 linux-aarch64"
EXPECTED_MACOS="-"
TITLE="fix-cc-chain-suspect 7a1d6f4f5 (fork PR 82): MLton's regression suite on the debug runtime, against upstream main 5a90702f0"
CLAIM="the fix changes no regression test result on the debug runtime"
EXPECTED_LINUX="debug suite identical test by test"
MINUTES="30-60"

EXPECT --soft "debug regression suite, main against the fix*" 'text~^identical'
