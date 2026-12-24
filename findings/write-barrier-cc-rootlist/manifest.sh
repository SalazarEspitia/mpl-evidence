# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=finding
GROUP=lists
TITLE="The write barrier and a freed CC root list: upstream main 300aaf276 + PRs 272, 273, against the same with fork PR 44; and upstream main 41dbc1ad9, which has all three, against fork PR 79 on it"
AREA="write barrier, concurrent collection"
CLAIM="since upstream PR 258 (0ed83e7b7), HM_HH_maybeRequestCC merges finished concurrent collections at any depth, so a stolen child's write barrier can push into a root list mergeCompletedCCs has freed (a segfault in pthread_mutex_lock); fork PR 44 merges only at the leaf's depth, as before. Fork PR 79 closes a finished collection's root list under its locks and frees it through EBR, which covers that push and an entangled writer's too (see cc-rootlist-entangled)"
UPSTREAM="issue 281"
FORK_PR="44 (branch fix-maybe-request-cc-merge-depth); 79 (branch fix-cc-stack-lifetime)"
UPSTREAM_PR="292 (merged 2026-12-21, 41dbc1ad9; fork PR 44). Fork PR 79: none yet"
BUILDS="cf2-ab300 bfix-ab300 up-41db p79-78a3"
PLATFORMS="linux-x86_64 linux-aarch64 darwin-arm64"
EXPECTED_LINUX="x86-64, 16 cores (2026-11-30), 20 runs per build per cell: main 12 barrier crashes in 180 runs (2 6 200 w: 1, 7, 0 at procs 8, 16, 32; 200 ewr: 0, 3, 0; 1000 ewr: 0, 1, 0), the fix 0 of 180; issue 274's crash on both (main 33, the fix 35); on 1928961be + PRs 272, 273 at procs 8: main some barrier crashes (more on aarch64), fork PR 79 none"
EXPECTED_MACOS="procs 8, 40 runs per build per cell (2026-11-29): main 13 of 40 (2 6 200 ewr) and 8 of 40 (2 6 1000 ewr) barrier crashes, procs 4 1 of 40; the fix 0 of 120; on 1928961be: main some, fork PR 79 none"
MINUTES="4-10"

# the fix: no barrier crash, ever
EXPECT "classes *: fix, *" 'text~^barrier 0,'
# main: a race, so soft; on Linux the default cells rarely show it
EXPECT --soft "classes *: main, *" 'text~^barrier [1-9]'
EXPECT "classes *: pr79, *" 'text~^barrier 0,'
EXPECT "classes *: main41, *" 'text~^barrier 0,'
