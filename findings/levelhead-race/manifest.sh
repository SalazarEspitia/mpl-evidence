# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=finding
GROUP=ebr
TITLE="Path compression's stale store, forced by a probe: fork PR 71 without and with its CAS"
AREA="union-find, EBR, entanglement"
CLAIM="a thread compressing a path in a chunk it reached by entanglement can store a heap record's node after the chunk's owner has joined that heap and kept the chunk in a local collection that retired the node: the chunk then names a retired node, which EBR later frees (sequential consistency suffices). A test-only probe forces the interleaving; fork PR 71's CAS from the value the walk started from refuses the store"
UPSTREAM=""
FORK_PR="71 (branch fix-levelhead-depth-atomics)"
UPSTREAM_PR=""
BUILDS="lh-plain lh-cas"
PLATFORMS="linux-x86_64 linux-aarch64 darwin-arm64"
EXPECTED_LINUX="plain: RESULT STALE in every run (release ends, the node later freed while the chunk names it; debug fails the assertion at hierarchical-heap-collection.c:799); cas: RESULT OK in every run, release and debug"
EXPECTED_MACOS="not run yet; expected as on Linux"
MINUTES="5-15"

EXPECT "*: cas" 'right=all'
EXPECT "*: cas-dbg" 'right=all'
EXPECT "*: plain" 'wrong=all'
EXPECT "race: plain-dbg" 'crashed=all'
