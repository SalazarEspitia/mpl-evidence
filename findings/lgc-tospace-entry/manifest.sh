# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=finding
GROUP=reads-pins
TITLE="A local collection drops the remembered entry of an object pinned while it runs: upstream main 45d66a4e0 against fork PR 83, alone and on fork PR 82"
AREA="entangled reads (make_entangled), remembered sets, local collection"
CLAIM="an entangled read that pins an object's to-space copy during the owner's local collection files its entry in the from-space heap's set; the walk drops it, the copy stays pinned with nothing remembering it, and a later collection frees it under the reader: rare wrong values on main (about one run in 100 to 300 of the stress test), none with fork PR 83"
UPSTREAM="-"
FORK_PR="83 (branch fix-lgc-tospace-entry); 82 (branch fix-cc-chain-suspect) as a second base"
UPSTREAM_PR="-"
BUILDS="up-45d6 t83-c259 s82-45d6 s82t83-45d6 t83p52-45d6 t83v1-45d6"
PLATFORMS="linux-x86_64 linux-aarch64"
EXPECTED_LINUX="Since 2026-12-28 the folder runs fork PR 83's second version, c259c8eb9 on main 45d66a4e0; GitHub's runners (2026-12-28), 750 runs per build: x86-64 main 3 wrong and 2 crashed, aarch64 main 7 wrong, fork PR 83 all right on both; with fork PR 52 600 of 600 right on each; its first version, 600 each, 1 wrong (aarch64) and 1 crashed (x86-64). The first version (e56dced85 on 41dbc1ad9): x86-64, 16 cores under WSL2 (2026-12-22), 300 runs per build: main wrong in 3 (one cell each), fork PR 83 in none. On GitHub's runners with an older main (5a90702f0) and on macOS together: main 13 of 3,900, the fix 0 of 3,900. A run of this folder (150 runs per build) may show no failure on main"
EXPECTED_MACOS="not on CI here; the owner's Mac (2026-12-28), 750 runs per build: main 45d66a4e0 wrong in 2, fork PR 83 c259c8eb9 in none; the first version (2026-12-21), 750 runs per build: main wrong in 3, fork PR 83 in none; fork PR 82 alone failed 3 of 1,300, with fork PR 83 merged 0 of 1,300"
MINUTES="20-40"

# the failure is rare, so main's and 82's rows are soft: a run may show none
EXPECT --soft "stress, early, release: main" 'bad>=1'
# issue 287's bug can crash a run now and then with fork PR 83 too; with fork PR 52 as well, none should fail
EXPECT --soft "stress, early, release: 83" 'right=all'
EXPECT "stress, early, release: 83 + 52" 'right=all'
EXPECT --soft "stress, early, release: 83, first version" 'right=all'
EXPECT --soft "stress, early, release: 82" 'bad<=1'
EXPECT --soft "stress, early, release: 82 + 83" 'right=all'
EXPECT "stress, early, debug runtime: 83" 'right=all'
EXPECT --soft "stress, early, debug runtime: main" 'right=all'
