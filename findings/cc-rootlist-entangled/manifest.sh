# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=finding
GROUP=lists
TITLE="An entangled push into a finished CC's root list against its free, forced by a probe: upstream main 41dbc1ad9 against fork PR 79"
AREA="write barrier, concurrent collection"
CLAIM="a write barrier on another processor (a task that reached the heap through entanglement) can push into a finished concurrent collection's root list while mergeCompletedCCs frees it: a segfault in the push. A test-only probe forces the path; fork PR 79 closes the list under its locks and frees it through EBR, and every run is right"
UPSTREAM="issue 281"
FORK_PR="79 (branch fix-cc-stack-lifetime)"
UPSTREAM_PR=""
BUILDS="ccj-main-41db ccj-pr79-41db"
PLATFORMS="linux-x86_64 linux-aarch64 darwin-arm64"
EXPECTED_LINUX="release and debug: main crashes (or fails a debug check) in most other and uaf runs, fork PR 79 right in every run of every mode. Until 2026-12-21 on main 1928961be, where the debug runs needed upstream PRs 290 and 297 merged in"
EXPECTED_MACOS="as on Linux (CI 2026-12-14: 16 of 16 rows matched)"
MINUTES="15-30"

EXPECT "off: *" 'right=all'
EXPECT "otheroff: *" 'right=all'
EXPECT "*: pr79" 'right=all'
EXPECT "*: pr79-dbg" 'right=all'
EXPECT --soft "other: main" 'crashed>=1'
EXPECT --soft "uaf: main" 'crashed>=1'
