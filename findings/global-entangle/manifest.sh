# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=finding
GROUP=depth0
TITLE="The depth-0 hole through entanglement: upstream main 1928961be against fork PR 5"
AREA="entanglement, GC"
CLAIM="a sibling that keeps cells it read through a ref in the root heap (a top-level val, or a ref made while the boot thread is still in its depth-0 chunk) loses them: the barriers skip depth-0 objects, so the cells aren't pinned and the owner's local collection frees them (a segfault, or a debug check of a freed chunk); fork PR 5 moves the boot thread off that chunk and every run is right"
UPSTREAM="issue 115 (related)"
FORK_PR="5 (branch fix-boot-depth0-chunk)"
UPSTREAM_PR="297 (open)"
BUILDS="up-1928 f5-1928"
PLATFORMS="linux-x86_64 linux-aarch64 darwin-arm64"
EXPECTED_LINUX="main: global and local crash in most runs (release SIGSEGV, debug a freed chunk's magic); fork PR 5: every run right; noread right on both"
EXPECTED_MACOS="not run yet; expected as on Linux"
MINUTES="10-25"

EXPECT "*: pr5" 'right=all'
EXPECT "*: pr5-dbg" 'right=all'
EXPECT "noread: *" 'right=all'
EXPECT --soft "global: main" 'bad>=1'
EXPECT --soft "local: main" 'bad>=1'
EXPECT --soft "global: main-dbg" 'bad>=1'
EXPECT --soft "local: main-dbg" 'bad>=1'
