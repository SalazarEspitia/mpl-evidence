# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=finding
GROUP=reads-pins
TITLE="Read barrier: an entangled read can use an object whose chunk the owner's local collection has freed (upstream main 8fc581924)"
AREA="entanglement, read barrier, local collection"
CLAIM="an entangled read returns, and pins, an object whose chunk the owner's local collection frees inside the read barrier's window"
UPSTREAM="issue 287"
FORK_PR=""
UPSTREAM_PR=""
BUILDS="m8fc"
PLATFORMS="linux-x86_64 linux-aarch64 darwin-arm64"
EXPECTED_LINUX="the owner's machine (2026-12-01, x86-64, 32 threads, 10 runs per procs 2-32): main release 48 of 50 failed (crashes, Fail: Sequence.length, WRONG, 1 hang); debug procs 2 4 of 4, procs 4 2 of 4, procs 8 1 of 4 at assertions; the control 20 of 20 right"
EXPECTED_MACOS="main 8fc581924: release 7 of 9 failed (6 segfaults, 1 WRONG), debug 6 of 6 assertions; the control 6 of 6 right at procs 4 and 8"
MINUTES="5-15"

EXPECT "control (r in the parent's heap): main, *" 'right=all'
EXPECT --soft "group A, release: main, *" 'bad>=1'
EXPECT --soft "group A, debug runtime: main, *" 'bad>=1'
