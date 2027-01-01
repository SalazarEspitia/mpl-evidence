# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=finding
GROUP=reads-pins
TITLE="Write barrier: issue 270's reproducers on upstream main 8fc581924 and with the depth cap (fork PR 50)"
AREA="entanglement, write barrier"
CLAIM="capping manage_entangled's unpin depth by the source's heap and the thread removes issue 270's assertion, crashes and lost joins"
UPSTREAM="issue 270"
FORK_PR="50"
UPSTREAM_PR="293 (merged 2026-12-20, 75888d51f)"
BUILDS="m8fc cap"
PLATFORMS="linux-x86_64 linux-aarch64"
EXPECTED_LINUX="CI (2026-12-01, 4 cores): main fails every bug row but the no-fork churn on x86-64, which ends at about 2 GB; the cap right in 34 of 34 runs on each of x86-64 and aarch64; the owner's machine (16 cores, procs 2-16) the same, 39 of 39"
EXPECTED_MACOS="main: every reproducer fails (assertion, crash, hang, memory); the cap: every run right (fork PR 50's Testing)"
MINUTES="8-15"

# main: the bug (a schedule, so the release rows are soft); the controls are right
EXPECT "main: wb217, debug runtime" 'right=0'   # the assertion; on CI the abort sometimes hangs after it (killed at the limit)
EXPECT "main: wb217b nowrite, release (control)" 'right=all'
EXPECT --soft "main: wb217b write, release" 'right=0'
EXPECT --soft "main: forkleftgc write, release" 'right=0'
EXPECT --soft "main: nofork write, release" 'right=0'
EXPECT --soft "main: gcbefore write, release" 'right=0'
EXPECT --soft "main: join write, release, max-cc-depth 1" 'right=0'
EXPECT "main: join nowrite, release, max-cc-depth 1 (control)" 'right=all'
# the cap: every row right
EXPECT "cap: *" 'right=all'
