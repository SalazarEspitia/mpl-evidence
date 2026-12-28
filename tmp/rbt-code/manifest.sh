# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields. TEMPORARY folder (branch tmp-rbt), not for merging.
KIND=finding
AREA="entanglement, memory ordering"
UPSTREAM=""
FORK_PR=""
UPSTREAM_PR=""
BUILDS="up-41db rbf-1ee3 rbt-rel rbt-prim"
PLATFORMS="linux-x86_64 linux-aarch64"
EXPECTED_MACOS="-"
TITLE="Fork PRs 58 and 59, and 59's store as a compiler primitive: generated code and reads that skip the barrier"
CLAIM="every fast path loads the field first; a release store after every write barrier; no read skips the barrier but on main"
EXPECTED_LINUX="every fast path loads the field first; a release store after every write barrier; no read skips the barrier but on main"
MINUTES="10-20"
