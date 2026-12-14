# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=finding
GROUP=lists
TITLE="An entangled push into a finished CC's root list against its free, forced by a probe: upstream main 1928961be against fork PR 79"
AREA="write barrier, concurrent collection"
CLAIM="a write barrier on another processor (a task that reached the heap through entanglement) can push into a finished concurrent collection's root list while mergeCompletedCCs frees it: a segfault in the push. A test-only probe forces the path; fork PR 79 closes the list under its locks and frees it through EBR, and every run is right"
UPSTREAM="issue 281"
FORK_PR="79 (branch fix-cc-stack-lifetime)"
UPSTREAM_PR=""
BUILDS="ccj-main ccj-pr79 ccj-main-5w ccj-pr79-5w"
PLATFORMS="linux-x86_64 linux-aarch64 darwin-arm64"
EXPECTED_LINUX="release: main crashes in most other and uaf runs, fork PR 79 right in every run of every mode; debug: both stop at the depth-0 hole's assertion unless fork PR 5 and upstream PR 290 are in, and then fork PR 79 is right in every run, apart from a rare hang in same's debug runs that main has too"
EXPECTED_MACOS="as on Linux (CI 2026-12-14: 16 of 16 rows matched)"
MINUTES="15-30"

EXPECT "off: *" 'right=all'
EXPECT "otheroff: *" 'right=all'
EXPECT "*: pr79" 'right=all'
EXPECT "other: pr79-5w-dbg" 'right=all'
EXPECT "uaf: pr79-5w-dbg" 'right=all'
# same, debug: a rare hang on both builds (aarch64 1 of 30 runs each, 2026-12-14; killed at 180 s with no output), so
# a hang is soft there; a crash or a wrong result stays hard
EXPECT "same: pr79-5w-dbg" 'crashed=0' 'wrong=0'
EXPECT --soft "same: pr79-5w-dbg" 'right=all'
EXPECT --soft "other: main" 'crashed>=1'
EXPECT --soft "uaf: main" 'crashed>=1'
