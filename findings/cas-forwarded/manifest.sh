# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=finding
GROUP=reads-pins
TITLE="F1 (an ML compare-and-swap reports a swap done that wasn't): fork PR 57 against fork PR 52 without the repair"
AREA="ML compare-and-swap, forwarding, local collection, entanglement"
CLAIM="a local collection forwards an object before writing its new address into the fields that held it; a compare-and-swap expecting the new address then fails on the old one, and its result, followed through the forwarding pointer, equals the expected value: the swap is reported done and wasn't. With a delay that widens the window, fork PR 52 without the repair reports such swaps in most rounds; with PR 57's repair (swap again over the older address) in none"
UPSTREAM="- (needs the fixes for issues 285, in main as PR 291, and 287)"
FORK_PR="57 (branch fix-cas-forwarded)"
UPSTREAM_PR="-"
BUILDS="up-41db f57-b964 d52-1603 dfold-b964"
PLATFORMS="linux-x86_64 linux-aarch64"
EXPECTED_LINUX="Since 2026-12-28 the folder runs fork PR 57's head b964d1d11 on upstream main 41dbc1ad9 (from 2026-12-21, its earlier head bec5c25b3; from 2026-12-16, 4253ecfdc on 1928961be; before, 617a1228c on ad125186b). The head on CI 2026-12-13 (temporary branch tmp-onetry, both architectures; main was still ad125186b there): with the delay, PR 43 + PR 52 3 of 3 runs wrong, PR 57 release 3 of 3 and debug 2 of 2 right; without the delay main 3 of 3 wrong, PR 57 3 of 3 right; issue 287's program on PR 57 right in every run (20 per architecture) but 2 of 5 at procs 8 with MPL's flags on x86-64 (the fast-path reordering), 10 of 10 with -fno-tree-sink. Earlier, 617a1228c on CI 2026-12-04 (4-core runners, both architectures, two runs): with the delay, PR 43 + PR 52 without the repair 85-93 of 100 rounds with a swap reported done and not done, PR 57 0 of 100 (release 6 of 6, debug 4 of 4); without the delay, main wrong in round 1 only (issue 285's lost store), PR 57 right (3 of 3); issue 287's program on PR 57: aarch64 16 of 16 right, x86-64 12 of 16 (the fast-path reordering; 10 of 10 with -fno-tree-sink)"
EXPECTED_MACOS="not on CI here; the owner's Mac (2026-12-04): with the delay, 97 of 100 rounds (each of 3 runs) on PR 43 + PR 52, 0 of 100 with PR 57 (release 3 of 3, debug 3 of 3)"
MINUTES="20-45"

EXPECT --soft "delay, release: d52, *" 'bad>=1'
EXPECT "delay, release: dfold, *" 'right=all'
EXPECT "delay, debug runtime: dfold, *" 'right=all'
EXPECT "no delay, release: f57, *" 'right=all'
# x86-64: GCC's -ftree-sink can move the read barrier's header test ahead of the read (the fast-path fix, not this
# PR's), so the plain f57 build is held to all right only on aarch64
EXPECT --on "linux-aarch64" "issue 287's program, release: f57, *" 'right=all'
EXPECT "issue 287's program, release: f57nts, *" 'right=all'
