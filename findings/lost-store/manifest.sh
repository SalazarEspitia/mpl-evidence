# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=finding
GROUP=reads-pins
TITLE="Stores lost to a local collection's write-back: upstream main against fork PR 43"
AREA="GC (local collection), entanglement"
CLAIM="a local collection's first phase writes a field back with a plain store, so a store another task made into an entangled array between the read and the write-back is silently lost; fork PR 43's compare-and-swap keeps it"
UPSTREAM="issue 285"
FORK_PR="43 (branch lgc-cas-writeback)"
UPSTREAM_PR="291 (merged 2026-12-21, e356252d5)"
BUILDS="up-300a lcw"
PLATFORMS="linux-x86_64 linux-aarch64 darwin-arm64"
EXPECTED_LINUX="GitHub's runners, procs 4 (2026-11-30): main wrong in every run, release and debug, on x86-64 and arm64 (18-20 of 20 rounds lost stores); the fix right in every run"
EXPECTED_MACOS="procs 4: main lost stores in 118 of 120 rounds (release 58 of 60, debug 60 of 60), every run wrong; the fix 0 of 120"
MINUTES="1"
WATCH=yes          # main's rows on upstream main's head; on ubuntu-latest every run of main was wrong (2026-11-30)
WATCH_ENV="SIDES=main MAIN_BUILD=main"

# the fix: right everywhere
EXPECT "lost.sml, fix, *" 'right=all'
EXPECT "lost.sml debug runtime, fix, *" 'right=all'
# main: a race, so soft; on the Mac every run lost stores
EXPECT --soft "lost.sml, main, *" 'wrong>=1'
EXPECT --soft "lost.sml debug runtime, main, *" 'wrong>=1'
