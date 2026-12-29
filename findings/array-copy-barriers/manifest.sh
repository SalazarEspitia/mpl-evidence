# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=finding
GROUP=standalone
TITLE="Array.copy of pointers without the barriers: upstream main against fork PR 60"
AREA="basis, runtime, GC (local collection)"
CLAIM="Array.copy, ArraySlice.copy and Array.copyVec of 5 or more pointers store them with no write barrier, so a task's local collections move or free what its parent's array then points to: an ordinary parallel program crashes on main; fork PR 60 copies them with an SML loop, through the barriers, and runs right"
UPSTREAM=""
FORK_PR="60 (branch fix-seqcopy-barrier)"
UPSTREAM_PR="315 (open)"
BUILDS="up-45d6 seqloop"
PLATFORMS="linux-x86_64 linux-aarch64 darwin-arm64"
EXPECTED_LINUX="main fails in every run of the copying programs (38 of 38 on x86-64 and on aarch64, 2026-12-27), nearly always with a crash; the fix right in every run"
EXPECTED_MACOS="main crashes in every run of the copying programs; with an Array.update per line instead it is right; the fix right in every run"
MINUTES="1-2"
WATCH=yes          # the main rows run on main
WATCH_ENV="SIDES=main MAIN_BUILD=main"

# the fix: right everywhere
EXPECT "*, fix, *" 'right=all'
# the control: the same program with an Array.update per line, on main
EXPECT "fmtblocks update, main, *" 'right=all'
# main: it needs a local collection between the copy and the join, so soft; on the Mac every run crashed
EXPECT --soft "fmtblocks slice, main, *" 'bad>=1'
EXPECT --soft "array-copy-par, main, *" 'bad>=1'
