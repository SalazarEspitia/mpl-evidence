# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=finding
GROUP=reads-pins
TITLE="Header atomics (fork PR 54): issue 287's program on upstream main 41dbc1ad9, the branch, and the branch with fork PR 52"
AREA="entanglement, read barrier, local collection, object headers, memory ordering"
CLAIM="the runtime reads object headers with plain loads while other threads change them atomically, a data race in C11 with nothing seen as compiled today; the branch makes those accesses atomic and changes only memory orders: alone it fails issue 287's program as main does, merged with fork PR 52 every run is right (on x86-64 with -fno-tree-sink, the read barrier's fast-path reordering being PR 52's open case)"
UPSTREAM="issue 287 (related)"
FORK_PR="54 (branch fix-hdr-atomics)"
UPSTREAM_PR="-"
BUILDS="up-41db hdr-74b8 hdr52-1603"
PLATFORMS="linux-x86_64 linux-aarch64"
EXPECTED_LINUX="Since 2026-12-28 the folder runs main 41dbc1ad9, fork PR 54's head 74b860c55 and it with fork PR 52 16033e420 (from 2026-12-21, with a925ba3fe; before, ad125186b, 45d944582 and 26ac51fac, whose results follow). CI 2026-12-04 (4-core runners): main and the branch alone fail at procs 4 and 8 in every run (procs 2: x86-64 3 and 2 of 5 right, aarch64 5 of 5); hdr52 aarch64 15 of 15 right, x86-64 13 of 15 (2 wrong at procs 8: GCC's -ftree-sink), 15 of 15 with -fno-tree-sink; debug procs 2: main and hdr 1 of 2 right on x86-64, hdr52 1 of 2 (x86-64) and 2 of 2 (aarch64); the control right everywhere"
EXPECTED_MACOS="not on CI here; the owner's Mac (2026-12-04): main 2 of 2 segfaults at procs 4; the branch alone 3 of 3 failed at procs 4; with PR 52 15 of 15 right, debug 2 of 2"
MINUTES="10-25"

EXPECT "control (r in the parent's heap): *" 'right=all'
EXPECT --soft "group A, release: main, *" 'bad>=1'
EXPECT --soft "group A, release: hdr, *" 'bad>=1'
# x86-64: GCC's -ftree-sink can move the read barrier's header test ahead of the read (fork PR 52's open case, not
# this branch's), so hdr52 is held to all right on aarch64 and in the -fno-tree-sink build
EXPECT --on "linux-aarch64" "group A, release: hdr52, *" 'right=all'
EXPECT --soft --on "linux-x86_64" "group A, release: hdr52, *" 'right=all'
EXPECT "group A, release: hdr52nts, *" 'right=all'
EXPECT --soft "group A, debug runtime: hdr52, *" 'right=all'
