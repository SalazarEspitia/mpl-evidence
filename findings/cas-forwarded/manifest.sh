# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=finding
GROUP=reads-pins
TITLE="F1 (an ML compare-and-swap reports a swap done that wasn't): fork PR 57 against PR 43 + PR 52 without the repair"
AREA="ML compare-and-swap, forwarding, local collection, entanglement"
CLAIM="a local collection forwards an object before writing its new address into the fields that held it; a compare-and-swap expecting the new address then fails on the old one, and its result, followed through the forwarding pointer, equals the expected value: the swap is reported done and wasn't. With a delay that widens the window, PR 43 + PR 52 without the repair reports such swaps in most rounds; with PR 57's repair (swap again over the older address) in none"
UPSTREAM="- (stacked on the fixes for issues 285 and 287)"
FORK_PR="57 (branch fix-cas-forwarded)"
UPSTREAM_PR="-"
BUILDS="ad12 f57 d4352 dfold"
PLATFORMS="linux-x86_64 linux-aarch64"
EXPECTED_LINUX="CI 2026-12-04 (4-core runners, both architectures, two runs): with the delay, PR 43 + PR 52 without the repair 85-93 of 100 rounds with a swap reported done and not done, PR 57 0 of 100 (release 6 of 6, debug 4 of 4); without the delay, main wrong in round 1 only (issue 285's lost store), PR 57 right (3 of 3); issue 287's program on PR 57: aarch64 16 of 16 right, x86-64 12 of 16 (the fast-path reordering; 10 of 10 with -fno-tree-sink)"
EXPECTED_MACOS="not on CI here; the owner's Mac (2026-12-04): with the delay, 97 of 100 rounds (each of 3 runs) on PR 43 + PR 52, 0 of 100 with PR 57 (release 3 of 3, debug 3 of 3)"
MINUTES="20-45"

EXPECT --soft "delay, release: d4352, *" 'bad>=1'
EXPECT "delay, release: dfold, *" 'right=all'
EXPECT "delay, debug runtime: dfold, *" 'right=all'
EXPECT --soft "no delay, release: main, *" 'bad>=1'
EXPECT "no delay, release: f57, *" 'right=all'
# x86-64: GCC's -ftree-sink can move the read barrier's header test ahead of the read (the fast-path fix, not this
# PR's), so the plain f57 build is held to all right only on aarch64
EXPECT --on "linux-aarch64" "issue 287's program, release: f57, *" 'right=all'
EXPECT "issue 287's program, release: f57nts, *" 'right=all'
