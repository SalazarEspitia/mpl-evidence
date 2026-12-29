# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=finding
GROUP=suspects
TITLE="The parallel join clear: upstream main 8fc581924 against the maintainer's proposal (no LGC during the clear), with a probe; and fork PRs 87 and 88, two versions of the proposal on main 45d66a4e0"
AREA="entanglement, collection, scheduler"
CLAIM="after PR 278, a local collection between ES_takeClearSet and the clear moves or frees suspects without seeing their entries; raising the thread's minimum local-collection depth during the clear closes that window"
UPSTREAM="issue 261"
FORK_PR="87 (branch fix-parclear-no-lgc) and 88 (branch fix-parclear-runtime), two versions of one fix; earlier branches try-parclear-no-lgc, probe-parclear-count"
UPSTREAM_PR=""
BUILDS="pcmain pcnolgc up-45d6 pcl-e882 pcl-2129"
PLATFORMS="linux-x86_64 linux-aarch64"
EXPECTED_LINUX="CI (2026-11-30, 4 cores, procs 1-4, 5 runs per release row): main crashed in 9 of 35 release runs on x86-64 and 7 of 35 on aarch64 (the probe fired in 7 and 8), the proposal 35 of 35 right with the probe at 0; debug main 4 of 6 and 5 of 6 at the numSuspects assertion, the proposal 6 of 6. The owner's machine (32 threads): main crashed in 21 of 90, the proposal 0 of 90. Fork PR 87 on main 45d66a4e0 (CI, 2026-12-27): main crashed in 112 of 430 runs on x86-64 and 14 of 430 on aarch64, fork PR 87 in 0 of 860. Fork PR 88: a 32-thread x86-64 machine, 2026-12-29, main crashed in 62 of 160 release runs, fork PRs 87 and 88 in 0 of 160 each; CI, 2026-12-29, main in 16 of 130 on x86-64 and 13 of 130 on aarch64, fork PRs 87 and 88 in none"
EXPECTED_MACOS="release, 10 runs per cell: main's probe fires in 6 of 9 cells, the proposal's in none (90 runs); all right on both. Debug: main fails the numSuspects assertion; the proposal right at procs 1, very slow at procs 2"
MINUTES="30-80"

# the proposal: right, and no chunk freed under a suspect entry
EXPECT "t3 plain*: route, *" 'right=all'
EXPECT "t3 half*: route, *" 'right=all'
EXPECT "t3 tree*: route, *" 'right=all'
EXPECT "t3 big*: route, *" 'right=all'
EXPECT "probe t3 *: route, *" 'text~^0 '
EXPECT "t3 debug *, procs 1: route, *" 'right=all'
# the debug runtime at procs 2 and up is very slow on main and the route alike (mostly its concurrent collections), so
# a run there can reach the time limit: reported, not a failure
EXPECT --soft "t3 debug *, procs 2: route, *" 'right=all'
# fork PRs 87 and 88 (main45's crashes: a race, and few on aarch64)
EXPECT "fork PR 87, *: 87" 'right=all'
EXPECT "fork PR 88, *: 88" 'right=all'
EXPECT --soft "fork PR 87, t3 *: main45" 'bad>=1'
EXPECT --soft --on 'linux-x86_64' "fork PR 87, writer and reader, *: main45" 'bad>=1'
# main: the window is hit in most plain and half cells (soft: a race)
EXPECT --soft "probe t3 plain, procs 2: main, *" 'text~^[1-9]'
EXPECT --soft "probe t3 half, procs 2: main, *" 'text~^[1-9]'
EXPECT --soft "t3 debug *: main, *" 'bad>=1'   # a schedule: main's debug runs at procs 1 can miss the window
