# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=finding
GROUP=depth0
TITLE="The depth-0 hole through entanglement: upstream main 1928961be against fork PR 5"
AREA="entanglement, GC"
CLAIM="a sibling that keeps cells it read through a ref in the root heap (a top-level val, or a ref made while the boot thread is still in its depth-0 chunk) loses them: the barriers skip depth-0 objects, so the cells aren't pinned and the owner's local collection frees them (a segfault, or a debug check of a freed chunk); fork PR 5 moves the boot thread off that chunk and every run is right"
UPSTREAM="issue 115 (related)"
FORK_PR="5 (branch fix-boot-depth0-chunk)"
UPSTREAM_PR="297 (merged 2026-12-20, c19004b8c)"
BUILDS="up-1928 f5-1928 p43-1928 p43f5-1928 f57-4253 f57f5-4253"
PLATFORMS="linux-x86_64 linux-aarch64 darwin-arm64"
EXPECTED_LINUX="main: global and local crash in most runs (release SIGSEGV, debug a freed chunk's magic); fork PR 5: every run right; noread right on both; fork PR 57's swap test: round 1 refuses swaps without fork PR 5 (main, PR 43, PR 57), never with it"
EXPECTED_MACOS="main: global crashes in every run (release SIGSEGV; debug a freed chunk's magic or a levelHead assertion), local was right in all 3 runs of the first macOS run; fork PR 5: every run right; the swap test as on Linux"
MINUTES="15-35"

EXPECT "*: pr5" 'right=all'
EXPECT "*: pr5-dbg" 'right=all'
EXPECT "noread: *" 'right=all'
EXPECT --soft "global: main" 'bad>=1'
EXPECT --soft "local: main" 'bad>=1'
EXPECT --soft "global: main-dbg" 'bad>=1'
EXPECT --soft "local: main-dbg" 'bad>=1'
# cas: round 1 never refuses with fork PR 5; without it, round 1 refuses in some run (soft: a race)
EXPECT "cas rounds refused, *pr5" 'text~^(none|r([2-9]|[1-9][0-9]+)x)'
EXPECT --soft "cas rounds refused, main" 'text~^r1x'
EXPECT --soft "cas rounds refused, pr43" 'text~^r1x'
EXPECT --soft "cas rounds refused, pr57" 'text~^r1x'
