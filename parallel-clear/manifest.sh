# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=finding
TITLE="The parallel suspect clear against a local collection"
AREA="entanglement, scheduler, collection"
CLAIM="a third path to a stale suspect entry: the scheduler's parallel clear, when a local collection runs meanwhile"
UPSTREAM="issue 260, issue 261 (the third path)"
FORK_PR="36 (weak cells)"
UPSTREAM_PR=""
BUILDS="base weak"
PLATFORMS="linux-x86_64 linux-aarch64 darwin-arm64"
EXPECTED_LINUX="base mostly right, some crashes; weak cells all right and count the stale entries they dropped (above 0)"
EXPECTED_MACOS="the same, crashes rarer"
MINUTES="3-5"

EXPECT "weak, *" 'right=all'
EXPECT --soft "weak: stale entries*" 'text~^[1-9]'
