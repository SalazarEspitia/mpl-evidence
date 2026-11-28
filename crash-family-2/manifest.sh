# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=finding
TITLE="Crash family 2: the public remembered sets, upstream main dc5ddf163 against fork PRs 30, 31 and both"
AREA="entanglement, collection"
CLAIM="three crashes in the public remembered sets: A (a chunk appended during HM_foreachPublic), B (a torn entry), C (a store into a freed chunk); PR 272 removes A, PR 273 removes B, C remains"
UPSTREAM="issue 274"
FORK_PR="30, 31 (review copies of the upstream PRs)"
UPSTREAM_PR="272, 273"
BUILDS="up-dc5d cf2-a cf2-b cf2-ab"
PLATFORMS="linux-x86_64 linux-aarch64 darwin-arm64"
EXPECTED_LINUX="procs 4: main A in 4 of 20 runs, b A in 3 of 20, a and ab no A (0 in 160); B never seen on Linux; C at procs 16 and more in every build"
EXPECTED_MACOS="rarer: main A 19 and B 2 in 400 runs; a no A, b no B, ab neither (400 runs); a barrier crash in about one run in seven of every build"
MINUTES="2-5"

# each fix removes its class
EXPECT "classes: a, *" 'text~^A 0,'
EXPECT "classes: b, *" 'text~, B 0,'
EXPECT "classes: ab, *" 'text~^A 0, B 0,'
# the classes on main and with B alone show in some runs only (Linux), so soft
EXPECT --soft --on "linux-*" "classes: main, *" 'text~^A [1-9]'
EXPECT --soft --on "linux-*" "classes: b, *" 'text~^A [1-9]'
