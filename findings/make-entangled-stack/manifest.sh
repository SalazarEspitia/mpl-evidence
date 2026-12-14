# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=finding
GROUP=reads-pins
TITLE="make_entangled's recursion and the C stack: upstream main against fork PR 38"
AREA="entanglement, runtime"
CLAIM="make_entangled recurses once per pointer and overflows a worker's C stack on a long entangled list; an explicit stack (fork PR 38) runs right at every size"
UPSTREAM="issue 269"
FORK_PR="38 (branch fix-make-entangled-worklist)"
UPSTREAM_PR="276 (open)"
BUILDS="main mes"
PLATFORMS="linux-x86_64 linux-aarch64 darwin-arm64"
EXPECTED_LINUX="procs 4: main crashes at n 500000 (0 of 5), right up to 100000 (9 of 10); the fix right in every cell (procs 4 and 16); wide vvec1 crashes now and then on both builds (a separate problem)"
EXPECTED_MACOS="main overflows its 512 KiB worker stacks from n 100000 at procs 8, and in the wide test at procs 4; the fix all right"
MINUTES="1-3"
WATCH=yes          # the main rows run on main
WATCH_ENV="PARTS=t269 SIDES=main"

# the fix: right everywhere
EXPECT "t269, fix, *" 'right=all'
EXPECT "t269 debug runtime, fix, *" 'right=all'
EXPECT "wide vlist, fix, *" 'right=all'
EXPECT "wide vtup2, fix, *" 'right=all'
EXPECT --on "darwin-*" "wide vvec1, fix, *" 'right=all'
# vvec1 on Linux crashes now and then on both builds, the wide-payload problem of the README (not this finding)
EXPECT --soft --on "linux-*" "wide vvec1, fix, *" 'right=all'
# main: the stack overflows, in some runs; a race and a stack size, so soft
EXPECT --soft "t269, main, procs *, n 500000" 'bad>=1'
EXPECT --soft --on "darwin-*" "wide *, main, *" 'bad>=1'
