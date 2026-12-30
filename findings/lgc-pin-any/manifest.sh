# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=finding
GROUP=reads-pins
TITLE="The local collector and PIN_ANY objects make_entangled re-pinned: upstream main 8fc581924 against fork PR 45"
AREA="GC (local collection), entanglement"
CLAIM="make_entangled pins everything it reaches PIN_ANY at the readers' LCA but adds an entangled entry only for its root; tryUnpinOrKeepPinned then drops a deeper down-pointer entry, the object's only one, and the local collection frees it while readers still point to it; fork PR 45 keeps such an object by marking and scanning it"
UPSTREAM="issue 282"
FORK_PR="45 (branch fix-lgc-drop-pin-any)"
UPSTREAM_PR="296 (merged 2026-12-26, 45d66a4e0)"
BUILDS="m8fc pin"
PLATFORMS="linux-x86_64 linux-aarch64 darwin-arm64"
EXPECTED_LINUX="x86-64, 16 cores (2026-11-30), 5 runs per payload: main right in 7 of 30 (procs 8: vvec1 2, vtup2 0, vlist 1; procs 16: 2, 0, 2), the fix 30 of 30"
EXPECTED_MACOS="procs 8 (2026-11-29), 5 runs per payload: main right in 4 of 15 (vtup2 0, vvec1 0, vlist 4), the fix 15 of 15"
MINUTES="2-6"
WATCH=yes          # main's rows on upstream main's head
WATCH_ENV="SIDES=main MAIN_BUILD=main"

# the fix: right everywhere
EXPECT "t269s *: fix, *" 'right=all'
# main: a race, so soft
EXPECT --soft "t269s *: main, *" 'bad>=1'
