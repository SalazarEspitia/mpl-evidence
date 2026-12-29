# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=finding
GROUP=reads-pins
TITLE="Read barrier fast path: the suspect-bit test can come before the field load (upstream main 41dbc1ad9) and fork PR 58's acquire field load"
AREA="entanglement, read barrier, memory ordering, code generation"
CLAIM="the read barrier's inlined fast path loads the field and the header with two plain loads; GCC 15 and 16 move the field load after the header test, and arm64 may reorder the two, so an entangled read can return a newly stored down-pointer without the barrier; fork PR 58 loads the field with an acquire load, and no read skips the barrier and the checker finds no compiled fast path that reads the header first or loads the field plainly (on arm64 some by a weaker match; README, The scan)"
UPSTREAM="- (related: issue 287)"
FORK_PR="58 (branch fix-rb-fastpath-acquire)"
UPSTREAM_PR="-"
BUILDS="up-41db rbf-1ee3 p52-1603 p52rbf-1603"
PLATFORMS="linux-x86_64 linux-aarch64 darwin-arm64"
EXPECTED_LINUX="Since 2026-12-28 the folder runs main 41dbc1ad9, fork PR 58's head 1ee3820ec and fork PR 52's 16033e420 (from 2026-12-21, a925ba3fe; before, ad125186b, d5ba2d9c3 and 26ac51fac, whose results follow). CI 2026-12-02 and 2026-12-05 (4-core runners): x86-64 GCC 15.2 puts rbmp's header test first, and main skipped the barrier in every witness run (1,128-6,944 per 10^6 rounds, 8 runs); aarch64 GCC 13.3 keeps the field first and main skipped in none (8 runs); the fix 0 skips in every run (C and native code generators); the 37-program scan: main x86-64 GCC 10,324 of 10,332 fast paths header first, aarch64 every fast path plain, the fix 0 unordered with each compiler; issue 287's program on fork PR 52, x86-64: 4 of 16 runs wrong, with the fix 0 of 16"
EXPECTED_MACOS="CI 2026-12-05 (scan only): Apple clang 21 main 7,647 header first and 2,473 plain of 10,120 fast paths, the fix 0 unordered; the owner's Mac (Apple M5 Pro): witness main 306 skips in 30 runs with Apple clang (2,036 with GCC 16), the fix 0 in 30; with Apple clang no skip round read a bad value (damage seen only with GCC 16). CI 2026-12-28: main skipped in 5 of 5 witness runs with Apple clang and in 5 of 5 with vibe-arm64, the fix in none of 10"
MINUTES="20-40"

# The fix: no skip, every fast path ordered, with the C compiler and the native code generators.
EXPECT "witness: fix, *" 'right=all'
EXPECT "vibe witness: fix, *" 'right=all'
EXPECT "compile: fix, *" 'text~^(copy [0-9]+: field first \((mov|ldar|ldapr)\)(, |; )?)+$'
EXPECT "scan: fix, *, fast paths" 'text~^unordered 0 '
EXPECT "scan: *, compile failures" 'text~^0$'
EXPECT "issue 287's program: p52+fix, *" 'right=all'
EXPECT "vibe: main, *" 'text~^0$'
EXPECT --on 'linux-x86_64' "vibe: fix, *" 'text~^0$'
EXPECT --on 'linux-aarch64' "vibe: fix, *" 'text~^[1-9][0-9]*$'
EXPECT --on 'darwin-arm64' "vibe: fix, *" 'text~^[1-9][0-9]*$'
# Main on x86-64: GCC 15's -ftree-sink puts the header test first, so the witness skips (every run so far, at 10^3
# per 10^6 rounds or more); this rests on the runner's GCC (15.2 on ubuntu-latest, 2026-12).
EXPECT --on 'linux-x86_64' "compile: main, *" 'text~^(copy [0-9]+: header first \([a-z]+\)(, |; )?)+$'
EXPECT --on 'linux-x86_64' "witness: main, *" 'bad>=1'
EXPECT --on 'linux-x86_64' "scan: main, c, fast paths" 'text~^unordered [1-9]'
EXPECT --on 'linux-x86_64' "scan: main, clang, fast paths" 'text~^unordered [1-9]'
EXPECT --on 'linux-x86_64' "scan: main, vibe-amd64, fast paths" 'text~^unordered 0 '
# Main on arm64: every fast path is unordered (header first, or a plain ldr of the field the processor may reorder);
# with the field first, a skip needs the processor's reordering, which no witness run on Linux aarch64 has shown.
EXPECT --on 'linux-aarch64' "scan: main, *, fast paths" 'text~^unordered [1-9]'
EXPECT --on 'darwin-arm64' "scan: main, *, fast paths" 'text~^unordered [1-9]'
EXPECT --soft --on 'linux-aarch64' "compile: main, rbmp, -O1*" 'text~^(copy [0-9]+: field first \(ldr\)(, |; )?)+$'
EXPECT --soft --on 'linux-aarch64' "witness: main, *" 'right=all'
EXPECT --soft --on 'darwin-arm64' "witness: main, *" 'bad>=1'
EXPECT --soft "vibe witness: main, *" 'right=all'
# Issue 287's program on fork PR 52 alone: on x86-64 the fast-path skip makes some runs wrong (a race: soft).
EXPECT --soft --on 'linux-x86_64' "issue 287's program: p52, *" 'bad>=1'
EXPECT --soft --on 'linux-aarch64' "issue 287's program: p52, *" 'right=all'
