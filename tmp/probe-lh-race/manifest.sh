# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields. TEMPORARY folder (branch
# tmp-review3), not for merging.
KIND=finding
TITLE="fork PR 71: path compression's stale store, forced by a probe (temporary)"
AREA="regression"
CLAIM="plain store: STALE; CAS: OK"
UPSTREAM=""
FORK_PR="71"
UPSTREAM_PR=""
BUILDS="lhplain lhcas"
PLATFORMS="linux-x86_64 linux-aarch64"
EXPECTED_LINUX="plain rows STALE (debug also asserts), cas rows OK"
EXPECTED_MACOS="-"
MINUTES="30-40"

