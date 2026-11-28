# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=finding
TITLE="EBR false sharing: EBR's blocks from malloc against 128-byte aligned"
AREA="EBR, performance"
CLAIM="EBR's three blocks come from malloc and can share cache lines; 128-byte alignment makes msvspots faster"
UPSTREAM="issue 271"
FORK_PR="36 (carries the change; branch gc-ebr-align)"
UPSTREAM_PR=""
BUILDS="main ebr weak0 weak"
PLATFORMS="linux-x86_64 linux-aarch64 darwin-arm64"
EXPECTED_LINUX="weak-cells pair, quiet 16-core (32-thread) machine: aligned 23% faster at 3 processors, 27% at 4, 22-40% at 5 to 8"
EXPECTED_MACOS="about 14% faster"
MINUTES="3-6"

# timing on shared runners is an indication only, so soft
EXPECT --soft "weak cells, procs *" 'text~aligned [0-9]+% faster'
