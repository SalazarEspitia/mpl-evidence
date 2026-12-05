# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=finding
GROUP=lists
TITLE="Crash family 2: the public remembered sets, upstream main dc5ddf163 against fork PRs 30, 31 and both"
AREA="entanglement, collection"
CLAIM="three crashes in the public remembered sets: A (a chunk appended during HM_foreachPublic), B (a torn entry), C (a store into a freed chunk); PR 272 removes A, PR 273 removes B, C remains; a second program, wcspace, crashes in A too, and only PR 272 removes it"
UPSTREAM="issue 274"
FORK_PR="30, 31 (review copies of the upstream PRs); 19 (issue 260's fix, in the part wcspace; merged upstream as PR 277)"
UPSTREAM_PR="272, 273"
BUILDS="up-dc5d cf2-a cf2-b cf2-ab lgc260"
PLATFORMS="linux-x86_64 linux-aarch64 darwin-arm64"
EXPECTED_LINUX="procs 4: main A in 4 of 20 runs, b A in 3 of 20, a and ab no A (0 in 160); B never seen on Linux; C at procs 16 and more in every build; wcspace at procs 4-16: A in 7 of 30 runs of main, 0 of 30 with PR 272, 4 with PR 273, 8 with issue 260's fix"
EXPECTED_MACOS="rarer: main A 19 and B 2 in 400 runs; a no A, b no B, ab neither (400 runs); a barrier crash in about one run in seven of every build; wcspace: A in some runs without PR 272 (1 of 2 with PR 273, 1 of 2 with issue 260's fix), and wrong results on every build at times (a separate finding)"
MINUTES="4-9"

# each fix removes its class
EXPECT "classes: a, *" 'text~^A 0,'
EXPECT "classes: b, *" 'text~, B 0,'
EXPECT "classes: ab, *" 'text~^A 0, B 0,'
# the classes on main and with B alone show in some runs only (Linux), so soft
EXPECT --soft --on "linux-*" "classes: main, *" 'text~^A [1-9]'
EXPECT --soft --on "linux-*" "classes: b, *" 'text~^A [1-9]'
# wcspace: PR 272 removes class A there too (Linux 0 of 30); main's A shows in some runs only, so soft
EXPECT "wcspace classes: a, *" 'text~^A 0,'
EXPECT --soft --on "linux-*" "wcspace classes: main, *" 'text~^A [1-9]'
