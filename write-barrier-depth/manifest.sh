# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=finding
TITLE="Write barrier: an unpin depth deeper than the writing thread (upstream main)"
AREA="entanglement, write barrier"
CLAIM="the write barrier's entangled branch can pin an object deeper than the writing thread (assign.c:217)"
UPSTREAM="issue 270"
FORK_PR=""
UPSTREAM_PR=""
BUILDS="main"
PLATFORMS="linux-x86_64 linux-aarch64 darwin-arm64"
EXPECTED_LINUX="not run before this pack: the CI Linux columns are the first"
EXPECTED_MACOS="debug runtime: assertion in 3 of 3; release: 5 of 5 crash with the write, 5 of 5 right without"
MINUTES="2-6"
WATCH=yes          # every row runs on main

EXPECT "wb217, debug runtime" 'crashed=all'
EXPECT "wb217b nowrite, release (control)" 'right=all'
EXPECT "wb217b write, release" 'right=0'
