# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields. TEMPORARY folder (branch
# tmp-ccsus), not for merging.
KIND=finding
TITLE="fix-cc-chain-suspect 7a1d6f4f5 (fork PR 82): MPL's examples, MLton's regression suite (release and debug runtime) and a stress test of cross-task reads during concurrent collections, against upstream main 5a90702f0"
AREA="regression"
CLAIM="the fix changes no example or test result; the stress test marks fewer suspects with the fix and is right on both when its rounds run inside a par"
UPSTREAM=""
FORK_PR="82"
UPSTREAM_PR=""
BUILDS="up-5a90 ccs"
PLATFORMS="linux-x86_64 linux-aarch64"
EXPECTED_LINUX="examples identical run by run; suite and debug suite identical test by test; ccsusn right in every run on both; fewer suspects marked with the fix"
EXPECTED_MACOS="-"
MINUTES="60-120"

EXPECT "examples, main against the fix*" 'text~^identical'
EXPECT "examples, fix" 'right=all'
EXPECT --soft "examples, main" 'right=all'
EXPECT "regression suite, main against the fix*" 'text~^identical'
EXPECT --soft "debug regression suite, main against the fix*" 'text~^identical'
EXPECT "ccsusn (rounds inside a par), fix" 'right=all'
EXPECT --soft "ccsusn (rounds inside a par), main" 'right=all'
EXPECT --soft "ccsus (refs possibly at depth 0), fix" 'right=all'
EXPECT --soft "ccsus (refs possibly at depth 0), main" 'right=all'
EXPECT "suspects marked per run (median), main / fix" 'text~fewer with the fix'
