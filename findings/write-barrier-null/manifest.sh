# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=finding
GROUP=reads-pins
TITLE="Debug write barrier: NULL passed to traverseAndCheck (issue 286), on main 8fc581924 and with fork PR 46"
AREA="entanglement, write barrier, debug runtime"
CLAIM="the debug runtime's write barrier passes NULL to traverseAndCheck (assign.c:223); fork PR 46 passes the required depth"
UPSTREAM="issue 286"
FORK_PR="46"
UPSTREAM_PR="290 (merged 2026-12-20, 8dc850396)"
BUILDS="m8fc w286"
PLATFORMS="linux-x86_64 linux-aarch64"
EXPECTED_LINUX="CI (2026-12-01, 4 cores, procs 4): debug main 3 of 3 SIGSEGV on x86-64 and aarch64, the fix 3 of 3 right; release right; without detection main fails to link, the fix links"
EXPECTED_MACOS="debug runtime: main 3 of 3 SIGSEGV, the fix 3 of 3 right; release right on both; without detection main fails to link, the fix links"
MINUTES="5-10"

EXPECT "main: wnull2, debug runtime" 'crashed=all'
EXPECT "fix: wnull2, debug runtime" 'right=all'
EXPECT "main: wnull2, release" 'right=all'
EXPECT "fix: wnull2, release" 'right=all'
EXPECT "main: link, -debug true -detect-entanglement false" 'text~^fails'
EXPECT "fix: link, -debug true -detect-entanglement false" 'text~^links'
