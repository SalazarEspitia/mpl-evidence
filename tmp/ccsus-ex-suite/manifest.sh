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
TITLE="fix-cc-chain-suspect 7a1d6f4f5 (fork PR 82): MPL's examples and MLton's regression suite, against upstream main 5a90702f0"
CLAIM="the fix changes no example or regression test result"
EXPECTED_LINUX="examples identical run by run; suite identical test by test"
MINUTES="30-60"

EXPECT "examples, main against the fix*" 'text~^identical'
EXPECT "examples, fix" 'right=all'
EXPECT --soft "examples, main" 'right=all'
EXPECT "regression suite, main against the fix*" 'text~^identical'
