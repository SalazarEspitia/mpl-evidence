# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields. TEMPORARY folder (branch tmp-rbacq),
# not for merging.
KIND=finding
TITLE="Read barrier fast path: the acquire field load on fork PR 52 (issue 287's program) and on fork PR 57 + PR 5 (the compare-and-swap test)"
AREA="entanglement, read barrier, memory ordering, code generation"
CLAIM="the x86-64 failures that -fno-tree-sink removed are gone with the acquire field load"
UPSTREAM="287"
FORK_PR="52, 57, 5"
UPSTREAM_PR=""
BUILDS="p52 p52acq f57b5 f57b5acq"
PLATFORMS="linux-x86_64 linux-aarch64"
EXPECTED_LINUX="x86-64 without the branch: 287 wrong in some runs, later-round refused swaps; with it: right"
EXPECTED_MACOS="-"
MINUTES="25-45"

EXPECT "287, release: p52acq, *" 'right=all'
EXPECT "lostcas *, release: f57b5acq, *" 'right=all'
