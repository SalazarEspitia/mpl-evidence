# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields. TEMPORARY folder (branch
# tmp-restack-106), not for merging.
KIND=finding
TITLE="fork PR 28 (gc-retire-dead-stats) after the 2026-12-15 restack of fork PRs 24-28, 34cc04b08, against before, 86a28cb59: MLton's regression suite and MPL's examples"
AREA="regression"
CLAIM="the suite gives the same results test by test, and the examples the same run by run"
UPSTREAM=""
FORK_PR="-"
UPSTREAM_PR=""
BUILDS="f28-old f28-new"
PLATFORMS="linux-x86_64 linux-aarch64"
EXPECTED_LINUX="suite identical, test by test; examples 13 of 13 in each flavour and processor count on both, identical run by run"
EXPECTED_MACOS="-"
MINUTES="30-50"

EXPECT "regression suite, main against the fix" 'text~^identical'
EXPECT "examples, main against the fix*" 'text~^identical'
EXPECT "examples, fix" 'right=all'
EXPECT "examples, main" 'right=all'
