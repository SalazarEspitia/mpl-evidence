# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields. TEMPORARY folder (branch
# tmp-seqcopy), not for merging.
KIND=finding
TITLE="fix-seqcopy-barrier be0a84d49 (fork PR 60): MLton's regression suite with the new array-copy-par test, and MPL's examples, against upstream main 3c6935eb2"
AREA="regression"
CLAIM="array-copy-par fails on main and passes on the fix; every other test the same on both; the 13 examples pass, the same run by run"
UPSTREAM=""
FORK_PR="60"
UPSTREAM_PR=""
BUILDS="m3c sqc"
PLATFORMS="linux-x86_64 linux-aarch64"
EXPECTED_LINUX="suite: only array-copy-par differs (main crashes, the fix passes); examples 13 of 13 in each flavour and processor count, identical run by run"
EXPECTED_MACOS="-"
MINUTES="30-50"

EXPECT "regression suite, main against the fix" 'text~^different: 1 tests: array-copy-par'
EXPECT "array-copy-par, fix" 'text~^PASS'
EXPECT "array-copy-par, main" 'text~^DIFF'
EXPECT "examples, main against the fix*" 'text~^identical'
EXPECT "examples, fix" 'right=all'
EXPECT --soft "examples, main" 'right=all'
