# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields. TEMPORARY folder (branch
# tmp-review3), not for merging.
KIND=finding
TITLE="the CC root-list use after free, forced by a probe, without and with fix-cc-stack-lifetime (temporary)"
AREA="regression"
CLAIM="the fix removes the crash of the entangled push against the merge's free"
UPSTREAM=""
FORK_PR=""
UPSTREAM_PR=""
BUILDS="pccm pctac pcp5"
PLATFORMS="linux-x86_64 linux-aarch64"
EXPECTED_LINUX="main: uaf and other crash; fix: every mode right"
EXPECTED_MACOS="-"
MINUTES="45-60"

