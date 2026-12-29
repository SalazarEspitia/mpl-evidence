# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=finding
GROUP=reads-pins
TITLE="Read barrier: an entangled read can use an object whose chunk the owner's local collection has freed (upstream main 41dbc1ad9; fork PR 52's fix)"
AREA="entanglement, read barrier, local collection"
CLAIM="an entangled read returns, and pins, an object whose chunk the owner's local collection frees inside the read barrier's window; fork PR 52 closes the window (a per-processor counter the collection waits on): issue 287's program is right on aarch64, and on x86-64 when GCC keeps the field's load before the header test (-fno-tree-sink)"
UPSTREAM="issue 287"
FORK_PR="52 (branch fix-src-acq-window)"
UPSTREAM_PR="-"
BUILDS="up-41db p52-1603"
PLATFORMS="linux-x86_64 linux-aarch64 darwin-arm64"
EXPECTED_LINUX="Since 2026-12-28 the folder runs main 41dbc1ad9 and fork PR 52's head 16033e420 (from 2026-12-21, its earlier head a925ba3fe; before, main 8fc581924 and 26ac51fac, whose results follow). main: the owner's machine (2026-12-01, x86-64, 32 threads, 10 runs per procs 2-32): release 48 of 50 failed (crashes, Fail: Sequence.length, WRONG, 1 hang); debug procs 2 4 of 4, procs 4 2 of 4, procs 8 1 of 4 at assertions; the control 20 of 20 right. Fork PR 52, CI 2026-12-02 (4-core runners): aarch64 right everywhere; x86-64 right at procs 2 and 4, WRONG at procs 8 in 3 of 4 and 7 of 15 runs (GCC 15's -ftree-sink, the fast-path order), 0 of 15 with -fno-tree-sink"
EXPECTED_MACOS="main 8fc581924: release 7 of 9 failed (6 segfaults, 1 WRONG), debug 6 of 6 assertions; the control 6 of 6 right at procs 4 and 8. Fork PR 52 on the owner's Mac (2026-12-01): 20 of 20 release and 9 of 9 debug runs right"
MINUTES="15-30"

EXPECT "control (r in the parent's heap): main, *" 'right=all'
EXPECT --soft "group A, release: main, *" 'bad>=1'
EXPECT --soft "group A, debug runtime: main, *" 'bad>=1'
EXPECT "control (r in the parent's heap): p52, *" 'right=all'
# the fix's default build: the read barrier's inlined fast path can test the header before loading the field (GCC's
# -ftree-sink on x86-64; Apple clang compiles most fast paths that way too), so a read can skip the barrier; that is
# not this fix's window, so p52 is held to all right on aarch64 Linux and in the -fno-tree-sink build, softly elsewhere
EXPECT --on "linux-aarch64" "group A, release: p52, *" 'right=all'
EXPECT --soft --on "linux-x86_64" "group A, release: p52, *" 'right=all'
EXPECT --soft --on "darwin-*" "group A, release: p52, *" 'right=all'
EXPECT --on "linux-*" "group A, release: p52nts, *" 'right=all'
EXPECT --soft "group A, debug runtime: p52, *" 'right=all'
