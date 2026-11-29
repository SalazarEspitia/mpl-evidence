# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=guard
TITLE="IntInf results larger than a block: upstream PR 247 before and after its merge, and main"
AREA="IntInf, GC"
CLAIM="an IntInf result larger than a block shared its multi-block chunk with the objects allocated after it, where HM_getChunkOf can't find their chunk (crashes); since PR 247 the chunk is closed once the result is in place"
UPSTREAM="issue 126"
FORK_PR="12 (closed; the branch went upstream as PR 247); fork PR 3, the first version (closed)"
UPSTREAM_PR="247 (merged 2026-11-24, 9418c55ce)"
BUILDS="up-6384 up-9418 main"
PLATFORMS="linux-x86_64 linux-aarch64 darwin-arm64"
EXPECTED_LINUX="before: intinf-store and intinf-par crash (segfault); after and main: every program right; bigvec-seq's debug run stops on an assertion on every build (enter()'s with the PR)"
EXPECTED_MACOS="before: intinf-store and intinf-par crash (bus error); after and main: every program right"
MINUTES="1-2"
WATCH_ENV="SIDES=main"   # the watch: main only (a guard is watched by default)

# the fix, as merged and on main: every run right
EXPECT "intinf-*, after, *" 'right=all'
EXPECT "intinf-*, main, *" 'right=all'
EXPECT "top-shift, after, *" 'right=all'
EXPECT "top-shift, main, *" 'right=all'
# before the merge: the crash (soft: a record of the bug)
EXPECT --soft "intinf-store, before, *" 'bad>=1'
EXPECT --soft "intinf-par, before, *" 'bad>=1'
# a static request larger than a block, not what PR 247 fixes: its debug runtime stops it at enter() (soft; the
# block size decides whether the vector is larger than a block)
EXPECT --soft "bigvec-seq, debug runtime, *" 'crashed=all'
