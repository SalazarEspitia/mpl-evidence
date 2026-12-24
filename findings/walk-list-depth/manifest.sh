# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=finding
GROUP=reads-pins
TITLE="Walk bug 1 (a suspect bit cleared too early, a write lost): upstream main 41dbc1ad9 against fork PR 55, change (a)"
AREA="entanglement, make_entangled's walk, suspect lists, joins"
CLAIM="make_entangled lists a reached mutable object at the walk's depth, deeper than its own heap; a join there clears its suspect bit while shallower forks are still open, a later reader takes the barrier's fast path, and a write is lost: on main every round loses it; change (a) lists the object no deeper than its heap, and no round loses it, release and debug"
UPSTREAM="-"
FORK_PR="55 (branch fix-walk-list-depth)"
UPSTREAM_PR="-"
BUILDS="up-41db w55-8575"
PLATFORMS="linux-x86_64 linux-aarch64"
EXPECTED_LINUX="Since 2026-12-21 the folder runs main 41dbc1ad9 and fork PR 55's head 8575f56d7 (before, ad125186b and c9184d549, whose results follow). CI 2026-12-04 (4-core runners, both architectures): main loses the write in every release run (15 of 15 per platform) and every debug run (x86-64: 1 wrong, 1 SIGSEGV per program; aarch64 4 of 4 wrong); change (a) right in every run (21 of 21), no assertion; the controls right"
EXPECTED_MACOS="not on CI here; the owner's Mac (2026-12-04): main 200 of 200 rounds lost (walkclear), 600 of 600 (walkgap); change (a) 0 of 3,200 and 0 of 1,000"
MINUTES="5-15"

# the bug needs three tasks at once and stolen forks, so main's rows are soft
EXPECT --soft "walkclear, release: main, *" 'bad>=1'
EXPECT --soft "walkgap, release: main, *" 'bad>=1'
EXPECT --soft "walkclear, debug runtime: main, *" 'bad>=1'
EXPECT --soft "walkgap, debug runtime: main, *" 'bad>=1'
EXPECT "walkclear, release: w55, *" 'right=all'
EXPECT "walkclear, debug runtime: w55, *" 'right=all'
EXPECT "walkgap, release: w55, *" 'right=all'
EXPECT "walkgap, debug runtime: w55, *" 'right=all'
EXPECT "control (no walk): *" 'right=all'
