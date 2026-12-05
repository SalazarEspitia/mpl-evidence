# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=finding
GROUP=reads-pins
TITLE="Write barrier: an unpin depth deeper than the writing thread (upstream main)"
AREA="entanglement, write barrier"
CLAIM="the write barrier's entangled branch can pin an object deeper than the writing thread (assign.c:217)"
UPSTREAM="issue 270"
FORK_PR="50 (the fix; tested in write-barrier-depth-fix/)"
UPSTREAM_PR=""
BUILDS="main"
PLATFORMS="linux-x86_64 linux-aarch64 darwin-arm64"
EXPECTED_LINUX="under gdb (2026-11-26, 27): debug runtime the assertion via make_entangled; release with the write 8 of 8 hung; lost work: forkleftgc 5 of 5 hung, forkrightgc and forkpure right"
EXPECTED_MACOS="debug runtime: assertion in 3 of 3; release: 5 of 5 crash with the write, 5 of 5 right without; lost work: forkleftgc 13 of 13 fail, the two controls 13 of 13 right"
MINUTES="3-7"
WATCH=yes          # every row runs on main

EXPECT "wb217, debug runtime" 'crashed=all'
EXPECT "wb217b nowrite, release (control)" 'right=all'
EXPECT "wb217b write, release" 'right=0'
# the lost work: the left branch's collection loses the join (a schedule: soft); the controls are right
EXPECT --soft "lost work: forkleftgc*" 'right=0'
EXPECT "lost work: forkrightgc*" 'right=all'
EXPECT "lost work: forkpure*" 'right=all'
