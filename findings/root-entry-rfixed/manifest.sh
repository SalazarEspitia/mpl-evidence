# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=finding
GROUP=reads-pins
TITLE="Walk bug 2 (a re-walked root with no remembered entry): upstream main 41dbc1ad9 against fork PR 56, RFixed"
AREA="entanglement, make_entangled's walk, remembered sets, pins, local collection"
CLAIM="a later walk rooted at an object pinned PIN_ANY without a remembered entry lowers its pin depth and adds no entry; a local collection then frees the root's chunk while a reader holds it: main's debug runtime stops at the freed chunk's suspect count, and on macOS the release runs read damaged data or crash; with RFixed (the root gets an entry whenever it is managed) every round is right, release and debug"
UPSTREAM="-"
FORK_PR="56 (branch fix-root-entry-rfixed)"
UPSTREAM_PR="-"
BUILDS="up-41db r56-b9ba"
PLATFORMS="linux-x86_64 linux-aarch64"
EXPECTED_LINUX="Since 2026-12-21 the folder runs main 41dbc1ad9 and fork PR 56's head b9baf1ff8 (before, ad125186b and 076b8f6c2, whose results follow). CI 2026-12-04 (4-core runners, both architectures): main's debug runtime stops at chunk.c's 0 == chunk->numSuspects in every run (8 of 8); main's release runs right (0 damaged in 618 rounds: the freed memory not reused before the read); RFixed right in every row, release and debug; the controls right; stalesrc's debug stop on both builds (x86-64 0 to 13 of 40, aarch64 1 or 2 of 40)"
EXPECTED_MACOS="not on CI here; the owner's Mac (2026-12-04): main 15 of 15 release runs damaged or crashed; RFixed 0 of 690 rounds damaged, 0 of 600 with an immutable root; stalesrc's debug stop 3 of 100 on both"
MINUTES="5-20"

# main's release rows: no expectation (right on Linux, damaged on macOS); main's debug row: soft
EXPECT --soft "rootentry, debug runtime: main, *" 'bad>=1'
EXPECT "rootentry, release: r56, *" 'right=all'
EXPECT "rootentry, debug runtime: r56, *" 'right=all'
EXPECT "rootimm, release: r56, *" 'right=all'
EXPECT "rootimm, debug runtime: r56, *" 'right=all'
EXPECT "control (no re-walk): *" 'right=all'
