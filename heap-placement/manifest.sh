# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=finding
TITLE="Heap placement: bit 30 of the heap's addresses clear or set"
AREA="entanglement, memory layout"
CLAIM="whether the stale entries crash depends on bit 30 of the heap's addresses: clear, always right; set, mostly crashes"
UPSTREAM="issue 261 (the heap-address comment)"
FORK_PR="36 (weak cells; the hint build is measurement only)"
UPSTREAM_PR=""
BUILDS="hint"
PLATFORMS="linux-x86_64 linux-aarch64 darwin-arm64"
EXPECTED_LINUX="bit 30 clear: 50 of 50 right; set: 4 of 50; default: 24 of 50"
EXPECTED_MACOS="clear 5 of 5, default 5 of 5, set 2 of 5: the way to see the bug on a Mac"
MINUTES="3-8"

EXPECT "bit 30 clear*" 'right=all'
EXPECT --soft "bit 30 set*" 'bad>=1'
