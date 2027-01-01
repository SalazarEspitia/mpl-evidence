# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=finding
GROUP=reads-pins
TITLE="A concurrent collection frees reachable objects when its heap's depth drops before the filter: upstream main 45d66a4e0 against fork PR 85"
AREA="concurrent collection (CC_tryUnpinOrKeepPinned), remembered sets, joins"
CLAIM="the filter of a concurrent collection compares an entangled entry's unpin depth with the heap's depth at that moment; when the task has joined since the collection was registered, the depth is one less, the filter drops entries that are all that keeps their objects, and the objects are freed while reachable: a short program fails nearly every run on main and none with fork PR 85, which compares with the depth at registration"
UPSTREAM="-"
FORK_PR="85 (branch fix-cc-filter-depth)"
UPSTREAM_PR="316 (open)"
BUILDS="up-45d6 ccfd-45d6"
PLATFORMS="linux-x86_64 linux-aarch64 darwin-arm64"
EXPECTED_LINUX="GitHub's runners (2026-12-27), 20 runs per row: main right in 0 of 20 at procs 2 and 0 of 20 at procs 4 on x86-64, 0 of 20 and 1 of 20 on aarch64 (wrong data, or a crash in tryMarkAndAddToWorkList); fork PR 85 20 of 20 in all four; the control (the collection ends before the join) right on main in 20 of 20. This folder (2026-12-28): the same counts, and the control right on both builds"
EXPECTED_MACOS="the owner's Mac (2026-12-26), 10 runs per row: main 0 of 10 at procs 2 and 6, fork PR 85 10 of 10. CI (2026-12-28), 20 runs per row: main 0 of 20 at procs 2 and 4, fork PR 85 20 of 20"
MINUTES="5-15"

EXPECT "one collection, *: 85" 'right=all'
EXPECT "control, *: main" 'right=all'
EXPECT "control, *: 85" 'right=all'
EXPECT "one collection, *: main" 'bad>=1'
