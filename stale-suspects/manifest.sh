# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=finding
TITLE="Stale suspect entries: the base against weak cells"
AREA="entanglement, collection"
CLAIM="suspect entries outlive the chunks they point into; a later clear writes into freed or reused memory"
UPSTREAM="issue 260, issue 261"
FORK_PR="36 (weak cells)"
UPSTREAM_PR=""
BUILDS="base weak"
PLATFORMS="linux-x86_64 linux-aarch64 darwin-arm64"
EXPECTED_LINUX="base crashes in most runs (32 of 80 right); weak cells 80 of 80"
EXPECTED_MACOS="base mostly right (see heap-placement/); weak cells all right"
MINUTES="5-10"

EXPECT "weak, *" 'right=all'
EXPECT --soft --on "linux-*" "base, *" 'bad>=1'
