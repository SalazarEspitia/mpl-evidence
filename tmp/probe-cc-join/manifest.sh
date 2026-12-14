# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields. TEMPORARY folder (branch
# tmp-review3), not for merging.
KIND=finding
TITLE="fork PR 70: the join's CC_DONE into a parent with a root list, forced by a probe (temporary)"
AREA="regression"
CLAIM="the path is reached; under SC both builds behave the same"
UPSTREAM=""
FORK_PR="70"
UPSTREAM_PR=""
BUILDS="pccjd pccj"
PLATFORMS="linux-x86_64 linux-aarch64"
EXPECTED_LINUX="off, same, other right in both builds; uaf SIGSEGV after the free"
EXPECTED_MACOS="-"
MINUTES="30-40"

