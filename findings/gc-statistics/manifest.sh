# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=finding
GROUP=standalone
TITLE="The GC statistics of issue 106: fork PRs 24-29, each against upstream main"
AREA="GC, statistics"
CLAIM="six PRs for issue 106: the heap's current and peak size (MPL.GC and gc-summary), per-processor CPU time, two counters that drift, and the statistics nothing updates removed; each one's check holds"
UPSTREAM="issue 106"
FORK_PR="24-29 (drafts; 25-28 stacked)"
UPSTREAM_PR=""
BUILDS="main gcs-24 gcs-25 gcs-26 gcs-27 gcs-28 gcs-29"
PLATFORMS="linux-x86_64 linux-aarch64 darwin-arm64"
EXPECTED_LINUX="each PR alone on ddb5b5c08 (2026-11-22, 23): builds with main's warnings and its check runs as expected"
EXPECTED_MACOS="every check holds (2026-11-27, on 5677a3830): heap figures plausible, peaks 1.2-1.8% below the peak memory, CPU-time lines per processor, bytes in scope 1.2 GB against main's 54-615 GB, 4 JSON fields per thread against 17"
MINUTES="3-6"

# every program runs right
EXPECT "PR 2[4-6] *, procs [0-9]" 'right=all'
EXPECT "check5, *" 'right=all'
EXPECT "check4, *" 'right=all'
# each PR's check: deterministic in what it compares, so hard
EXPECT "PR 24 *, the figure" 'text~between the .* and the peak: yes'
EXPECT "PR 2[56] *, the figures" 'text~within 20%: yes' 'text~not below the tree \([0-9.]*\): yes'
EXPECT "PR 26 *, the figures" 'text~Heap section.*: yes$'
EXPECT "PR 27 CPU time: *" 'text~processors: yes' 'text~at most 100%: yes'
EXPECT "PR 29 bytes in scope: *" 'text~smaller: yes'
EXPECT "PR 28 removed statistics: check4-removed" 'text~^with PR 28: does not compile'
EXPECT "PR 28 removed statistics: check4's JSON" 'text~fewer: yes'
