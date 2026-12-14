# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields. TEMPORARY folder (branch
# tmp-review3), not for merging.
KIND=finding
TITLE="fix-cc-stack-lifetime (ccsl, 8a3be480f), after the reviews of 2026-12-13: MLton's regression suite and MPL's examples against upstream main 1928961be"
AREA="regression"
CLAIM="the suite gives the same results as main test by test, and the 13 examples pass, the same run by run"
UPSTREAM=""
FORK_PR=""
UPSTREAM_PR=""
BUILDS="m1928 ccsl"
PLATFORMS="linux-x86_64 linux-aarch64"
EXPECTED_LINUX="suite identical to main's, test by test; examples 13 of 13 in each flavour and processor count, identical to main's run by run"
EXPECTED_MACOS="-"
MINUTES="30-50"

EXPECT "regression suite, main against the combination" 'text~^identical'
EXPECT "examples, main against the combination*" 'text~^identical'
EXPECT "examples, combo" 'right=all'
EXPECT --soft "examples, main" 'right=all'
