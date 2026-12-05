# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields. TEMPORARY folder (branch
# tmp-combo-all), not for merging.
KIND=finding
TITLE="combo-all (2127d8211: fork PRs 5 10 18 21 23 28 29 30 31 38 39 40 43 44 45 46 47 48 50 51 52 53 54 55 56 57 59): MLton's regression suite and MPL's examples against upstream main ad125186b"
AREA="regression"
CLAIM="the suite gives the same results as main test by test, and the 13 examples pass, the same run by run"
UPSTREAM=""
FORK_PR="5 10 18 21 23 28 29 30 31 38 39 40 43 44 45 46 47 48 50 51 52 53 54 55 56 57 59"
UPSTREAM_PR=""
BUILDS="ad12 combo"
PLATFORMS="linux-x86_64 linux-aarch64"
EXPECTED_LINUX="suite identical to main's, test by test; examples 13 of 13 in each flavour and processor count, identical to main's run by run"
EXPECTED_MACOS="-"
MINUTES="30-50"

EXPECT "regression suite, main against the combination" 'text~^identical'
EXPECT "examples, main against the combination*" 'text~^identical'
EXPECT "examples, combo" 'right=all'
EXPECT --soft "examples, main" 'right=all'
