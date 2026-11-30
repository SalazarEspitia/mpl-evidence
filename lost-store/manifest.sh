# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=finding
TITLE="Stores lost to a local collection's write-back: upstream main against fork PR 43"
AREA="GC (local collection), entanglement"
CLAIM="a local collection's first phase writes a field back with a plain store, so a store another task made into an entangled array between the read and the write-back is silently lost; fork PR 43's compare-and-swap keeps it"
UPSTREAM="-"
FORK_PR="43 (branch lgc-cas-writeback)"
UPSTREAM_PR=""
BUILDS="up-300a lcw"
PLATFORMS="linux-x86_64 linux-aarch64 darwin-arm64"
EXPECTED_LINUX="not run on Linux yet"
EXPECTED_MACOS="procs 4: main lost stores in 118 of 120 rounds (release 58 of 60, debug 60 of 60), every run wrong; the fix 0 of 120"
MINUTES="1"
WATCH=no           # until a Linux run (CI's ubuntu-latest runs the watch) shows main wrong in every run there;
                   # then WATCH=yes with WATCH_ENV="SIDES=main MAIN_BUILD=main"

# the fix: right everywhere
EXPECT "lost.sml, fix, *" 'right=all'
EXPECT "lost.sml debug runtime, fix, *" 'right=all'
# main: a race, so soft; on the Mac every run lost stores
EXPECT --soft "lost.sml, main, *" 'wrong>=1'
EXPECT --soft "lost.sml debug runtime, main, *" 'wrong>=1'
